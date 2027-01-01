"""Reaches Linear for the cycle-capacity and issue-move-gate hooks.
Holds the linear-issue module, the verdict that ends a run and project lookup.
"""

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


def lookup_project(reference):
    """The id, name and priority of a project given as a name, id, slug or identifier, or None with a note on stderr."""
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
        data = None

    projects = {project["id"]: project for project in dig(data, "projects", "nodes") or []}

    if len(projects) != 1:
        note(f"could not resolve the project {reference}")

        return None

    return next(iter(projects.values()))
