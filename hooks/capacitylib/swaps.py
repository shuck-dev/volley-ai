"""The swap rule: a full cycle takes an issue whose project outranks one it can make way for."""

from datetime import UTC, datetime, timedelta

from capacitylib.facts import (
    can_make_way,
    describe_candidate,
    left_for_good,
    priority_label,
    priority_weight,
    was_in_cycle,
)
from capacitylib.linear_access import allow, dig, linear, lookup_project, note
from capacitylib.queries import RECENT_QUERY

SWAP_WINDOW_MINUTES = 60
SWAP_ADVICE_LIMIT = 5
SWAPPABLE_STATE_TYPES = ("backlog", "unstarted", "triage")


class SwapAdvice:
    """What a CapacityGate does once its target cycle is full."""

    def settle_full_cycle(self, target):
        number = target["number"]
        incoming = lookup_project(self.incoming_project) if self.incoming_project else None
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
            f"Cycle {number} is full: {self.count_of(number)} issues against a capacity of {self.capacity_of(number):.1f}. "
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
