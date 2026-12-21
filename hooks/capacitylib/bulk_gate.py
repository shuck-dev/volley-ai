"""The bulk gate: judges a BulkUpdateIssue that moves every listed issue into one cycle."""

import os

from capacitylib.capacity_gate import CapacityGate
from capacitylib.facts import is_spike, left_for_good
from capacitylib.linear_access import allow, dig, fail_open, linear
from capacitylib.queries import BULK_ISSUE_QUERY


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

        cap = self.no_project_cap_of(target_number)

        if new_no_project > 0 and self.no_project_count_of(target_number) + new_no_project > cap:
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
            f"{self.capacity_of(target_number):.1f}, room for {self.room_of(target_number)}, and it moves {moving} in. "
            f"Move fewer, or save them one at a time with UpdateIssue, which can take a swap. {self.roll_forward_advice(target_number)}"
        )
