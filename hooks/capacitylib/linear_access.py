"""Reaches Linear for the cycle-capacity hook: the linear-issue module, the verdict that ends a run and project lookup."""

import importlib.util
import os
import sys

from capacitylib.queries import PROJECT_QUERY

LINEAR_ISSUE_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "linear-issue.py"
)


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
