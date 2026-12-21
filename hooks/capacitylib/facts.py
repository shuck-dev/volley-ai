"""Pure facts about priorities, cycles and issues that the cycle-capacity gates reason from."""

import math
import os
from datetime import UTC, datetime

from capacitylib.linear_access import dig, linear

CAPACITY_WINDOW = 3
# Cycles 12 to 17 show 0 or 2 completed because their issues closed outside Linear's completed category.
MINIMUM_COMPLETED_COUNT = 3
EXCLUDED_STATE_NAMES = ("Duplicate", "Canceled", "Retired", "Closed", "Completed")
LEFT_FOR_GOOD_STATE_TYPES = ("completed", "canceled")
# Linear ranks a project priority 1 Urgent to 4 Low, and 0 for none, which counts below Low.
PRIORITY_LABELS = {1: "Urgent", 2: "High", 3: "Medium", 4: "Low"}
NO_PRIORITY_WEIGHT = 5


def priority_weight(priority):
    return NO_PRIORITY_WEIGHT if priority in (None, 0) else priority


def priority_label(priority):
    return PRIORITY_LABELS.get(priority, "no")


def can_make_way(issue, incoming_weight):
    project = issue.get("project")

    return project is None or priority_weight(project.get("priority")) > incoming_weight


def jq_round(number):
    return math.floor(number + 0.5)


def display_number(number):
    return str(int(number)) if number == int(number) else repr(number)


def is_spike(labels):
    return any(
        isinstance(label.get("name"), str) and linear.ascii_lower(label["name"]) == "spike" for label in labels
    )


def find_target_cycle(cycles, request):
    """The cycle a save asks for: a type (current, next), a date, or a number, name or id."""

    if request.get("type") == "current":
        matches = [cycle for cycle in cycles if cycle.get("isActive")]
    elif request.get("type") == "next":
        matches = sorted((cycle for cycle in cycles if cycle.get("isFuture")), key=lambda cycle: cycle["number"])
    elif request.get("type") is not None:
        matches = []
    elif request.get("date") is not None:
        matches = sorted((cycle for cycle in cycles if holds_date(cycle, request["date"])), key=lambda cycle: cycle["number"])
    else:
        reference = request["ref"]
        matches = [
            cycle for cycle in cycles
            if str(cycle["number"]) == reference or cycle.get("name") == reference or cycle.get("id") == reference
        ]

    return matches[0] if matches else None


def holds_date(cycle, date):
    start = (cycle.get("startsAt") or "")[:10]
    end = (cycle.get("endsAt") or "")[:10]

    return start != "" and start <= date[:10] <= end


def current_time():
    """Now, or the instant CYCLE_CAPACITY_NOW names, which the tests set to hold the clock still."""

    override = os.environ.get("CYCLE_CAPACITY_NOW")

    return datetime.fromisoformat(override) if override else datetime.now(UTC)


def remaining_fraction(cycle, now):
    """The share of an active cycle still to run, 1 for any other cycle or one with no readable dates."""

    if not cycle.get("isActive"):
        return 1.0

    try:
        start = datetime.fromisoformat(cycle["startsAt"])
        end = datetime.fromisoformat(cycle["endsAt"])

        if end <= start:
            return 1.0

        return min(max((end - now) / (end - start), 0.0), 1.0)
    except (KeyError, TypeError, ValueError):
        return 1.0


def measure_capacity(cycles):
    """The mean completed count of the last cycles that completed work, or None when none did."""
    completed = [
        (cycle["number"], (cycle.get("completedScopeHistory") or [0])[-1] or 0)
        for cycle in cycles
        if cycle.get("isFuture") is False and cycle.get("isActive") is False
    ]
    recent = sorted((entry for entry in completed if entry[1] >= MINIMUM_COMPLETED_COUNT), reverse=True)[:CAPACITY_WINDOW]

    return sum(count for _, count in recent) / len(recent) if recent else None


def describe_candidate(issue):
    project = issue.get("project")
    where = "no project" if project is None else f"{project['name']}, {priority_label(project.get('priority'))} priority"

    return f"  {issue.get('identifier')} \"{issue.get('title')}\", {where}"


def left_for_good(issue):
    """An issue is left for good when it is no longer work still to do, and the counts leave it out."""

    state = issue.get("state") or {}

    return (
        state.get("type") in LEFT_FOR_GOOD_STATE_TYPES
        or state.get("name") in EXCLUDED_STATE_NAMES
        or issue.get("archivedAt") is not None
    )


def was_in_cycle(issue, cycle_id, since):
    """An issue was in the cycle at the window start when its first change in the window leaves it."""

    if (issue.get("createdAt") or "") >= since:
        return False

    changes = sorted(
        (
            change for change in issue["history"]["nodes"]
            if (change.get("createdAt") or "") >= since
            and (change.get("fromCycleId") is not None or change.get("toCycleId") is not None)
        ),
        key=lambda change: change["createdAt"],
    )

    if not changes:
        return dig(issue, "cycle", "id") == cycle_id

    return changes[0].get("fromCycleId") == cycle_id
