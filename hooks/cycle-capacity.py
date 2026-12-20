#!/usr/bin/env python3
"""Denies an issue save into a future cycle at or over capacity, and reports running totals after a save. Fails open when Linear cannot be read.
The rules live in trunk_dev_cycle/feedback_new_issues_skip_the_current_cycle.md and feedback_graduation_refills_upcoming_cycles.md.
"""

import importlib.util
import json
import math
import os
import sys
from datetime import UTC, datetime, timedelta

LINEAR_ISSUE_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "linear-issue.py")

CAPACITY_WINDOW = 3
# Cycles 12 to 17 show 0 or 2 completed because their issues closed outside Linear's completed category.
MINIMUM_COMPLETED_COUNT = 3
NO_CYCLE_PROJECT = "Open Source Release"
EXCLUDED_STATE_NAMES = ("Duplicate", "Canceled", "Retired", "Closed", "Completed")
SWAP_WINDOW_MINUTES = 60
SWAP_ADVICE_LIMIT = 5
NO_PROJECT_SHARE = 0.3
SWAPPABLE_STATE_TYPES = ("backlog", "unstarted", "triage")
LEFT_FOR_GOOD_STATE_TYPES = ("completed", "canceled")
# Linear ranks a project priority 1 Urgent to 4 Low, and 0 for none, which counts below Low.
PRIORITY_LABELS = {1: "Urgent", 2: "High", 3: "Medium", 4: "Low"}
NO_PRIORITY_WEIGHT = 5

ISSUE_QUERY = "query($id: String!) { issue(id: $id) { team { key } cycle { number } project { name } labels { nodes { name } } } }"
CYCLES_QUERY = """
  query($filter: TeamFilter!) {
    teams(filter: $filter) {
      nodes {
        key
        cycles(includeArchived: true, first: 50) {
          nodes { id number name startsAt endsAt isActive isFuture completedScopeHistory }
        }
      }
    }
  }"""
ISSUES_QUERY = """
    query($team: String!, $numbers: [Float!], $after: String) {
      issues(first: 250, after: $after, filter: {team: {key: {eq: $team}}, cycle: {number: {in: $numbers}}}) {
        pageInfo { hasNextPage endCursor }
        nodes { identifier title priority cycle { number } project { name priority } state { name type } }
      }
    }"""
BULK_ISSUE_QUERY = """
  query BulkIssueById($id: String!) {
    issue(id: $id) {
      id identifier team { key } cycle { number } project { name } labels { nodes { name } } state { name type }
    }
  }"""
LABEL_NAMES_QUERY = "query LabelNamesById($ids: [ID!]) { issueLabels(first: 50, filter: {id: {in: $ids}}) { nodes { name } } }"
PROJECT_QUERY = "query ProjectByReference($filter: ProjectFilter!) { projects(first: 5, filter: $filter) { nodes { id name priority } } }"
RECENT_QUERY = """
  query RecentIssueMoves($team: String!, $since: DateTimeOrDuration!) {
    issues(first: 100, filter: {team: {key: {eq: $team}}, updatedAt: {gt: $since}}) {
      pageInfo { hasNextPage }
      nodes {
        id identifier createdAt archivedAt state { name type } cycle { id } project { name priority }
        history(first: 50) { pageInfo { hasNextPage } nodes { createdAt fromCycleId toCycleId } }
      }
    }
  }"""


def load_linear_issue():
    spec = importlib.util.spec_from_file_location("linear_issue", LINEAR_ISSUE_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    return module


linear = load_linear_issue()


class Verdict(Exception):
    """Ends the run with the hook's JSON answer."""

    def __init__(self, output):
        super().__init__()
        self.output = output


def note(message):
    print(f"cycle-capacity: {message}", file=sys.stderr)


def allow():
    raise Verdict({})


def fail_open(reason):
    note(f"{reason}; allowing the save unchecked")
    allow()


def dig(value, *keys):
    for key in keys:
        if not isinstance(value, dict):
            return None

        value = value.get(key)

    return value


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


class ProjectResolver:
    """Resolves a project given as a name, id, slug or identifier, asking Linear once per reference."""

    def __init__(self):
        self.found = {}

    def lookup(self, reference):
        """The project's id, name and priority, or None with a note on stderr."""

        if reference not in self.found:
            self.found[reference] = self.query(reference)

            if self.found[reference] is None:
                note(f"could not resolve the project {reference}")

        return self.found[reference]

    def query(self, reference):
        clauses = [
            {"name": {"eqIgnoreCase": reference}},
            {"slugId": {"eq": reference.split("-")[-1]}},
            {"customIdentifier": {"eqIgnoreCase": reference}},
        ]

        if linear.is_uuid(reference):
            clauses.append({"id": {"eq": reference}})

        try:
            data = linear.graphql(PROJECT_QUERY, {"filter": {"or": clauses}})
        except linear.GraphQLError:
            return None

        projects = {project["id"]: project for project in dig(data, "projects", "nodes") or []}

        return next(iter(projects.values())) if len(projects) == 1 else None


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


def measure_capacity(cycles):
    """The mean completed count of the last cycles that completed work, or None when none did."""
    completed = [
        (cycle["number"], (cycle.get("completedScopeHistory") or [0])[-1] or 0)
        for cycle in cycles
        if cycle.get("isFuture") is False and cycle.get("isActive") is False
    ]
    recent = sorted((entry for entry in completed if entry[1] >= MINIMUM_COMPLETED_COUNT), reverse=True)[:CAPACITY_WINDOW]

    return sum(count for _, count in recent) / len(recent) if recent else None


class CapacityGate:
    def __init__(self, payload):
        self.event = payload.get("hook_event_name") or "PreToolUse"
        self.tool_input = payload.get("tool_input") or {}
        self.fields = linear.save_fields(self.tool_input)
        self.projects = ProjectResolver()
        self.totals = ""
        self.is_spike = is_spike(self.fields["labels"])
        self.current_cycle_number = ""
        self.existing_has_project = False
        self.team = self.fields["team"]
        self.project = self.fields["project"]

    def run(self):
        """Raises Verdict with the answer, which is {} when the save passes."""

        if self.fields["cycle"] is None:
            allow()

        self.read_existing_issue()
        self.deny_no_cycle_project()
        self.require_team()
        cycles = self.read_cycles()
        target = self.resolve_target(cycles)
        clearing_project_in_cycle = self.pass_cycles_that_need_no_check(target)
        self.capacity = measure_capacity(cycles)

        if self.capacity is None:
            fail_open("no past cycle completed any work to measure capacity from")

        self.no_project_cap = jq_round(self.capacity * NO_PROJECT_SHARE)
        self.candidates = sorted(cycle["number"] for cycle in cycles if cycle.get("isFuture"))
        upcoming = sorted(cycle["number"] for cycle in cycles if cycle.get("isFuture") or cycle.get("isActive"))
        self.read_counts(upcoming, target["number"])
        self.totals = "\n".join(self.total_line(number) for number in upcoming)

        if self.event == "PostToolUse":
            self.report_totals()

        self.check_pre_save(target, clearing_project_in_cycle)

    def read_existing_issue(self):
        issue_id = self.fields["id"]

        if not issue_id:
            return

        if not os.environ.get("LINEAR_API_KEY"):
            fail_open("LINEAR_API_KEY is not set")

        try:
            issue = linear.graphql(ISSUE_QUERY, {"id": issue_id}).get("issue")
        except linear.GraphQLError:
            fail_open(f"could not read issue {issue_id}")

        self.team = self.team or dig(issue, "team", "key") or ""
        self.project = self.project or dig(issue, "project", "name") or ""
        self.current_cycle_number = str(dig(issue, "cycle", "number") or "")
        self.existing_has_project = isinstance(issue, dict) and issue.get("project") is not None
        labels = dig(issue, "labels", "nodes") or []
        self.is_spike = self.is_spike or is_spike(labels)

    @property
    def incoming_project(self):
        return self.saved_project()

    def saved_project(self):
        return "" if self.fields["project_cleared"] else self.project

    def deny_no_cycle_project(self):
        if self.event != "PreToolUse":
            return

        self.deny_no_cycle_project_of(self.incoming_project)

    def deny_no_cycle_project_of(self, project):
        if self.resolved_name(project).lower() == NO_CYCLE_PROJECT.lower():
            self.deny(f"An issue in the {NO_CYCLE_PROJECT} project takes no cycle for now. Save it with the cycle empty.")

    def resolved_name(self, project):
        """A project given by id is resolved to its name, so the no-cycle project is found through it."""

        if linear.is_uuid(project) and os.environ.get("LINEAR_API_KEY"):
            return (self.projects.lookup(project) or {}).get("name", project)

        return project

    def require_team(self):
        if not os.environ.get("LINEAR_API_KEY"):
            fail_open("LINEAR_API_KEY is not set")

        if not self.team:
            fail_open("the save names no team and no issue to read one from")

    def read_cycles(self):
        clauses = [{"key": {"eqIgnoreCase": self.team}}, {"name": {"eqIgnoreCase": self.team}}]

        if linear.is_uuid(self.team):
            clauses.append({"id": {"eq": self.team}})

        try:
            data = linear.graphql(CYCLES_QUERY, {"filter": {"or": clauses}})
        except linear.GraphQLError:
            fail_open(f"could not read the cycles of team {self.team}")

        teams = dig(data, "teams", "nodes") or []

        if not teams or not teams[0].get("key"):
            fail_open(f"no team matches {self.team}")

        self.team_key = teams[0]["key"]

        return teams[0]["cycles"]["nodes"]

    def resolve_target(self, cycles):
        request = self.fields["cycle"]

        if not request:
            fail_open("the save names a cycle in a shape this hook cannot read")

        target = find_target_cycle(cycles, request)

        if target is None:
            fail_open(f"no cycle matches {json.dumps(request, separators=(',', ':'))}")

        return target

    def pass_cycles_that_need_no_check(self, target):
        """Passes a save into the current, a past or the issue's own cycle. Returns True for a project cleared in its cycle."""

        if self.event != "PreToolUse":
            return False

        clearing = False

        if str(target["number"]) == self.current_cycle_number:
            if not (self.fields["project_cleared"] and self.existing_has_project):
                allow()

            clearing = True

        if target.get("isFuture") is not True:
            allow()

        return clearing

    def read_counts(self, upcoming, target_number):
        self.counts = {}
        self.no_project_counts = {}
        self.target_issues = []
        cursor = None

        while True:
            variables = {"team": self.team_key, "numbers": upcoming, "after": cursor}

            try:
                page = linear.graphql(ISSUES_QUERY, variables)["issues"]
            except (linear.GraphQLError, KeyError):
                fail_open("could not read the issues of the upcoming cycles")

            for issue in (node for node in page["nodes"] if not left_for_good(node)):
                number = dig(issue, "cycle", "number")
                self.counts[number] = self.counts.get(number, 0) + 1

                if issue.get("project") is None:
                    self.no_project_counts[number] = self.no_project_counts.get(number, 0) + 1

                if number == target_number:
                    self.target_issues.append(issue)

            if not page["pageInfo"]["hasNextPage"]:
                break

            cursor = page["pageInfo"]["endCursor"]

    def count_of(self, number):
        return self.counts.get(number, 0)

    def no_project_count_of(self, number):
        return self.no_project_counts.get(number, 0)

    def has_room(self, number):
        return self.count_of(number) < self.capacity

    def room_of(self, number):
        return max(math.ceil(self.capacity) - self.count_of(number), 0)

    def takes_issue(self, number):
        """A project issue fits any cycle with room, and a no-project issue also needs the cycle under its cap."""

        return self.takes_with_project(number, bool(self.incoming_project))

    def takes_with_project(self, number, has_project):
        return self.has_room(number) and (has_project or self.no_project_count_of(number) < self.no_project_cap)

    def total_line(self, number):
        rounded_capacity = display_number(jq_round(self.capacity * 10) / 10)

        return (
            f"Cycle {number}: {self.count_of(number)} of {rounded_capacity}, room for {self.room_of(number)}, "
            f"no project {self.no_project_count_of(number)} of {self.no_project_cap}"
        )

    def deny(self, reason):
        if self.totals:
            reason = f"{reason}\nRunning totals:\n{self.totals}"

        raise Verdict({
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": reason,
            }
        })

    def report_totals(self):
        report = self.totals + self.graduation()

        raise Verdict({
            "hookSpecificOutput": {
                "hookEventName": "PostToolUse",
                "additionalContext": (
                    "cycle-capacity: running totals of the upcoming cycles after this save, counting the issue just saved:\n"
                    + report
                ),
            }
        })

    def graduation(self):
        """One line per future cycle with room, naming the cycle after it, or the Vault after the last, as its source."""
        lines = []

        for index, number in enumerate(self.candidates):
            if not self.has_room(number):
                continue

            following = self.candidates[index + 1] if index + 1 < len(self.candidates) else None
            source = f"cycle {following}" if following is not None else "the Vault"
            lines.append(f"Cycle {number} has room for {self.room_of(number)}: graduate issues into it from {source}.")

        if not lines:
            return ""

        return (
            "\nGraduation: refill each upcoming cycle with room from the one after it, highest priority first, then oldest. "
            f"A no-project issue graduates only while the cycle holds fewer than {self.no_project_cap} no-project issues. "
            "The current cycle is never refilled. Priority stays as Josh set it.\n" + "\n".join(lines)
        )

    def roll_forward_advice(self, target_number):
        """Where a denied issue goes instead: the first later cycle that takes it, or the Vault."""
        later = next((number for number in self.candidates if number > target_number and self.takes_issue(number)), None)

        if later is None:
            return "No later cycle has room; file it in the Vault with no cycle."

        return f"Cycle {later} has room ({self.count_of(later)} issues); file it there."

    def no_project_cap_reason(self, target_number):
        return (
            f"Cycle {target_number} has reached its no-project cap: {self.no_project_count_of(target_number)} no-project "
            f"issues against a cap of {self.no_project_cap}, 30% of a capacity of {self.capacity:.1f}. "
            f"Each cycle aims for 70% project issues and 30% no-project issues. {self.roll_forward_advice(target_number)}"
        )

    def deny_earlier_cycle_with_room(self, earlier):
        self.deny(
            f"Cycle {earlier} has room ({self.count_of(earlier)} issues against a capacity of {self.capacity:.1f}); "
            "file it there."
        )

    def check_pre_save(self, target, clearing_project_in_cycle):
        number = target["number"]

        if clearing_project_in_cycle:
            if self.no_project_count_of(number) < self.no_project_cap:
                allow()

            self.deny(self.no_project_cap_reason(number))

        self.look_up_spike_labels()
        earlier = None if self.is_spike else next((earlier_number for earlier_number in self.candidates if earlier_number < number and self.takes_issue(earlier_number)), None)

        if earlier is not None:
            self.deny_earlier_cycle_with_room(earlier)

        if self.has_room(number):
            if self.takes_issue(number):
                allow()

            self.deny(self.no_project_cap_reason(number))

        self.settle_full_cycle(target)

    def look_up_spike_labels(self):
        """A label sent by id carries no name, so its id is looked up. A failed lookup leaves the issue a non-spike."""
        label_ids = [label["id"] for label in self.fields["labels"] if label.get("id")]

        if self.is_spike or not label_ids:
            return

        try:
            data = linear.graphql(LABEL_NAMES_QUERY, {"ids": label_ids})
        except linear.GraphQLError:
            note(f"could not read the labels {json.dumps(label_ids, separators=(',', ':'))}; treating the issue as no spike")

            return

        self.is_spike = is_spike(dig(data, "issueLabels", "nodes") or [])

    def settle_full_cycle(self, target):
        number = target["number"]
        incoming = self.projects.lookup(self.incoming_project) if self.incoming_project else None
        incoming_weight = priority_weight(incoming.get("priority")) if incoming else None

        if incoming_weight is not None:
            try:
                credit = self.swap_balance(target, incoming_weight)
            except (linear.GraphQLError, ValueError, KeyError, TypeError):
                note("could not read the recent cycle moves; denying the full cycle without a swap")
            else:
                if credit > 0:
                    allow()

        guidance = self.swap_advice(number, incoming, incoming_weight)
        reason = (
            f"Cycle {number} is full: {self.count_of(number)} issues against a capacity of {self.capacity:.1f}. "
            f"{self.roll_forward_advice(number)}"
        )
        self.deny(reason + (f"\n{guidance}" if guidance else ""))

    def swap_balance(self, target, incoming_weight):
        """How many more issues moved into the target cycle recently than moved out to make way."""
        since_time = datetime.now(UTC) - timedelta(minutes=SWAP_WINDOW_MINUTES)
        since = since_time.strftime("%Y-%m-%dT%H:%M:%S.000Z")
        data = linear.graphql(RECENT_QUERY, {"team": self.team_key, "since": since})["issues"]

        if data["pageInfo"]["hasNextPage"]:
            raise ValueError("too many recently changed issues")

        for issue in data["nodes"]:
            history = issue["history"]
            last_change = (history["nodes"] or [{}])[-1].get("createdAt") or ""

            if history["pageInfo"]["hasNextPage"] and last_change >= since:
                raise ValueError("an issue history is longer than one page")

        own = self.fields["id"].lower()
        others = [
            issue for issue in data["nodes"]
            if issue.get("id") != own and linear.ascii_lower(issue.get("identifier") or "") != own
        ]
        moved_out = sum(
            1 for issue in others
            if was_in_cycle(issue, target["id"], since) and dig(issue, "cycle", "id") != target["id"]
            and not left_for_good(issue) and can_make_way(issue, incoming_weight)
        )
        moved_in = sum(
            1 for issue in others
            if dig(issue, "cycle", "id") == target["id"] and not was_in_cycle(issue, target["id"], since) and not left_for_good(issue)
        )

        return moved_out - moved_in

    def swap_advice(self, number, incoming, incoming_weight):
        """The swap guidance appended to the deny of a full cycle."""

        if not self.incoming_project:
            return "A swap needs this issue in a project that outranks the one it replaces, and it has none."

        if incoming_weight is None:
            return ""

        candidates = [
            issue for issue in self.target_issues
            if dig(issue, "state", "type") in SWAPPABLE_STATE_TYPES and can_make_way(issue, incoming_weight)
        ]
        candidates.sort(key=lambda issue: (
            issue.get("project") is not None,
            -priority_weight(dig(issue, "project", "priority")),
            -priority_weight(issue.get("priority")),
        ))

        if not candidates:
            return f"No issue in cycle {number} sits in a lower-priority project or none, so nothing can make way for this one."

        return "\n".join([
            f"A swap can make room: this issue's project, {incoming['name']}, has {priority_label(incoming.get('priority'))} priority.",
            f"Move one of these out of cycle {number}, within {SWAP_WINDOW_MINUTES} minutes, and each move out lets one issue in:",
            *(describe_candidate(issue) for issue in candidates[:SWAP_ADVICE_LIMIT]),
        ])


class BulkGate(CapacityGate):
    """A BulkUpdateIssue moves every listed issue into one cycle, adding the ones not already there."""

    def __init__(self, payload):
        super().__init__(payload)
        self.members = []
        self.movers = []

    @property
    def incoming_project(self):
        """The first mover's project when every mover has one, otherwise empty."""

        projects = [self.project_of(member) for member in self.movers]

        return projects[0] if projects and all(projects) else ""

    def project_of(self, member):
        """The project an issue holds after the save, from the save or the issue itself."""

        if "project" not in self.tool_input:
            return member["project"]

        return self.saved_project()

    def read_existing_issue(self):
        entries = self.tool_input.get("issues")

        if not isinstance(entries, list):
            fail_open("the save lists no issues this hook can read")

        listed_ids = linear.bulk_issue_ids(self.tool_input)

        if len(listed_ids) != len(entries):
            fail_open("the save lists an issue this hook cannot read")

        ids = []
        seen = set()

        for issue_id in listed_ids:
            key = linear.ascii_lower(issue_id)

            if key not in seen:
                seen.add(key)
                ids.append(issue_id)

        if not ids:
            allow()

        if not os.environ.get("LINEAR_API_KEY"):
            fail_open("LINEAR_API_KEY is not set")

        nodes = []

        for issue_id in ids:
            node = self.read_issue(issue_id)

            if node is None:
                fail_open(f"could not read issue {issue_id}")

            nodes.append(node)

        self.members = []
        seen_nodes = set()

        for node in nodes:
            identity = node.get("id") or node.get("identifier")
            key = linear.ascii_lower(identity) if isinstance(identity, str) and identity else ""

            if key:
                if key in seen_nodes:
                    continue

                seen_nodes.add(key)

            self.members.append({
                "cycle": str(dig(node, "cycle", "number") or ""),
                "project": dig(node, "project", "name") or "",
                "spike": is_spike(dig(node, "labels", "nodes") or []),
                "counted": not left_for_good(node),
            })

        self.team = self.team or dig(nodes[0], "team", "key") or ""

    def read_issue(self, issue_id):
        try:
            data = linear.graphql(BULK_ISSUE_QUERY, {"id": issue_id})
        except linear.GraphQLError:
            fail_open("could not read the issues of the save")

        if not isinstance(data, dict) or "issue" not in data:
            fail_open("could not read the issues of the save")

        return data["issue"] if isinstance(data["issue"], dict) else None

    def deny_no_cycle_project(self):
        if self.event != "PreToolUse":
            return

        for member in self.members:
            self.deny_no_cycle_project_of(self.project_of(member))

    def pass_cycles_that_need_no_check(self, target):
        """Passes a bulk save into the current or a past cycle while always returning False."""

        if self.event == "PreToolUse" and target.get("isFuture") is not True:
            allow()

        return False

    def check_pre_save(self, target, _clearing_project_in_cycle):
        number = str(target["number"])
        target_number = target["number"]
        counted = [member for member in self.members if member["counted"]]
        self.movers = [member for member in counted if member["cycle"] != number]
        staying_cleared = [
            member for member in counted
            if member["cycle"] == number and self.fields["project_cleared"] and member["project"]
        ]

        if not self.movers and not staying_cleared:
            allow()

        self.look_up_spike_labels()
        self.deny_when_an_earlier_cycle_takes_one(target_number)
        self.deny_when_the_batch_overflows(target_number)
        new_no_project = sum(1 for member in self.movers if not self.project_of(member)) + len(staying_cleared)

        if new_no_project > 0 and self.no_project_count_of(target_number) + new_no_project > self.no_project_cap:
            self.deny(self.no_project_cap_reason(target_number))

        allow()

    def deny_when_an_earlier_cycle_takes_one(self, target_number):
        non_spikes = [member for member in self.movers if not (member["spike"] or self.is_spike)]

        for earlier in (number for number in self.candidates if number < target_number):
            if any(self.takes_with_project(earlier, bool(self.project_of(member))) for member in non_spikes):
                self.deny_earlier_cycle_with_room(earlier)

    def deny_when_the_batch_overflows(self, target_number):
        moving = len(self.movers)

        if moving <= self.room_of(target_number):
            return

        self.deny(
            f"Cycle {target_number} is full for this save: {self.count_of(target_number)} issues against a capacity of "
            f"{self.capacity:.1f}, room for {self.room_of(target_number)}, and it moves {moving} in. "
            f"Move fewer, or save them one at a time with UpdateIssue, which can take a swap. {self.roll_forward_advice(target_number)}"
        )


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


def main():
    try:
        payload = json.load(sys.stdin)

        tool_name = payload.get("tool_name") if isinstance(payload, dict) else None

        if not (linear.is_issue_save_tool(tool_name) or linear.is_bulk_update_tool(tool_name)):
            allow()

        if (payload.get("hook_event_name") or "PreToolUse") not in ("PreToolUse", "PostToolUse"):
            allow()

        if not isinstance(payload.get("tool_input") or {}, dict):
            allow()

        gate_class = BulkGate if linear.is_bulk_update_tool(tool_name) else CapacityGate
        gate_class(payload).run()
    except Verdict as verdict:
        print(json.dumps(verdict.output))
    # Fails open so a hook bug never blocks a save.
    except Exception as error:  # noqa: BLE001
        note(f"{type(error).__name__}: {error}; allowing the save unchecked")
        print("{}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
