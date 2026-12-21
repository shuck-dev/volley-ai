"""The capacity gate: denies a save into a future cycle at or over capacity, and reports totals after one."""

import json
import math
import os

from capacitylib.facts import (
    current_time,
    display_number,
    find_target_cycle,
    is_spike,
    jq_round,
    left_for_good,
    measure_capacity,
    remaining_fraction,
)
from capacitylib.linear_access import (
    ProjectResolver,
    Verdict,
    allow,
    dig,
    fail_open,
    linear,
    note,
)
from capacitylib.queries import (
    CYCLES_QUERY,
    ISSUE_QUERY,
    ISSUES_QUERY,
    LABEL_NAMES_QUERY,
)
from capacitylib.swaps import SwapAdvice

NO_CYCLE_PROJECT = "Open Source Release"
NO_PROJECT_SHARE = 0.3


class CapacityGate(SwapAdvice):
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

        now = current_time()
        self.remaining_fractions = {cycle["number"]: remaining_fraction(cycle, now) for cycle in cycles}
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

    def capacity_of(self, number):
        """The full capacity, scaled down for the current cycle by the share of it still to run."""

        return self.capacity * self.remaining_fractions.get(number, 1.0)

    def no_project_cap_of(self, number):
        """The no-project cap is a share of the cycle's capacity, so it shrinks with the current cycle."""

        return jq_round(self.capacity_of(number) * NO_PROJECT_SHARE)

    def has_room(self, number):
        return self.count_of(number) < self.capacity_of(number)

    def room_of(self, number):
        return max(math.ceil(self.capacity_of(number)) - self.count_of(number), 0)

    def takes_issue(self, number):
        """A project issue fits any cycle with room, and a no-project issue also needs the cycle under its cap."""

        return self.takes_with_project(number, bool(self.incoming_project))

    def takes_with_project(self, number, has_project):
        cap = self.no_project_cap_of(number)

        return self.has_room(number) and (has_project or self.no_project_count_of(number) < cap)

    def total_line(self, number):
        rounded_capacity = display_number(jq_round(self.capacity_of(number) * 10) / 10)

        return (
            f"Cycle {number}: {self.count_of(number)} of {rounded_capacity}, room for {self.room_of(number)}, "
            f"no project {self.no_project_count_of(number)} of {self.no_project_cap_of(number)}"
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
        future_full_cap = self.no_project_cap_of(self.candidates[0])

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
            f"A no-project issue graduates only while the cycle holds fewer than {future_full_cap} no-project issues. "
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
            f"issues against a cap of {self.no_project_cap_of(target_number)}, 30% of a capacity of {self.capacity_of(target_number):.1f}. "
            f"Each cycle aims for 70% project issues and 30% no-project issues. {self.roll_forward_advice(target_number)}"
        )

    def deny_earlier_cycle_with_room(self, earlier):
        self.deny(
            f"Cycle {earlier} has room ({self.count_of(earlier)} issues against a capacity of {self.capacity_of(earlier):.1f}); "
            "file it there."
        )

    def check_pre_save(self, target, clearing_project_in_cycle):
        number = target["number"]

        if clearing_project_in_cycle:
            if self.no_project_count_of(number) < self.no_project_cap_of(number):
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
