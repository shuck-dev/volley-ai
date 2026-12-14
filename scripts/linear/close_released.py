#!/usr/bin/env python3
"""Move every Shuck issue in Completed to Closed once a release is verified in production.

Run with --dry-run first to list what would move; LINEAR_API_KEY must be set.
"""

import argparse
import json
import os
import sys
import urllib.error
import urllib.request

API_URL = "https://api.linear.app/graphql"
TEAM_KEY = "SH"
FROM_STATUS = "Completed"
TO_STATUS = "Closed"
PAGE_SIZE = 100

STATES_QUERY = """
query($team: String!) {
  workflowStates(filter: { team: { key: { eq: $team } } }) { nodes { id name } }
}
"""

ISSUES_QUERY = """
query($team: String!, $stateId: ID!, $pageSize: Int!, $after: String) {
  issues(
    first: $pageSize,
    after: $after,
    filter: { team: { key: { eq: $team } }, state: { id: { eq: $stateId } } }
  ) {
    nodes { id identifier title }
    pageInfo { hasNextPage endCursor }
  }
}
"""

UPDATE_MUTATION = """
mutation($id: String!, $stateId: String!) {
  issueUpdate(id: $id, input: { stateId: $stateId }) { success }
}
"""


def read_error_body(error: urllib.error.HTTPError) -> str:
    try:
        return error.read().decode()
    except OSError:
        return ""


def post_graphql(api_key: str, query: str, variables: dict) -> dict:
    body = json.dumps({"query": query, "variables": variables}).encode()
    request = urllib.request.Request(
        API_URL,
        data=body,
        headers={"Authorization": api_key, "Content-Type": "application/json"},
    )

    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            payload = json.loads(response.read())
    except urllib.error.HTTPError as error:
        raise RuntimeError(f"Linear request failed: {error} {read_error_body(error)}") from error
    except (OSError, ValueError) as error:
        raise RuntimeError(f"Linear request failed: {error}") from error

    if not isinstance(payload, dict) or payload.get("errors") or payload.get("data") is None:
        raise RuntimeError(f"Linear returned an unusable response: {payload}")

    return payload["data"]


def find_state_ids(api_key: str) -> tuple[str, str]:
    states = post_graphql(api_key, STATES_QUERY, {"team": TEAM_KEY})["workflowStates"]["nodes"]
    ids_by_name = {state["name"]: state["id"] for state in states}

    for name in (FROM_STATUS, TO_STATUS):
        if name not in ids_by_name:
            raise RuntimeError(f"No '{name}' status on team {TEAM_KEY}")

    return ids_by_name[FROM_STATUS], ids_by_name[TO_STATUS]


def find_completed_issues(api_key: str, completed_state_id: str) -> list[dict]:
    issues: list[dict] = []
    cursor = None

    while True:
        variables = {
            "team": TEAM_KEY,
            "stateId": completed_state_id,
            "pageSize": PAGE_SIZE,
            "after": cursor,
        }
        page = post_graphql(api_key, ISSUES_QUERY, variables)["issues"]
        issues.extend(page["nodes"])

        if not page["pageInfo"]["hasNextPage"]:
            return issues

        cursor = page["pageInfo"]["endCursor"]


def close_issue(api_key: str, issue: dict, closed_state_id: str) -> bool:
    variables = {"id": issue["id"], "stateId": closed_state_id}

    try:
        result = post_graphql(api_key, UPDATE_MUTATION, variables)
    except RuntimeError as error:
        print(f"{issue['identifier']}: failed, {error}", file=sys.stderr)

        return False

    if not (result.get("issueUpdate") or {}).get("success"):
        print(f"{issue['identifier']}: failed, Linear reported no success", file=sys.stderr)

        return False

    return True


def parse_arguments(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--dry-run", action="store_true", help="list what would close, change nothing")

    return parser.parse_args(argv)


def close_all(api_key: str, dry_run: bool) -> int:
    completed_state_id, closed_state_id = find_state_ids(api_key)
    issues = find_completed_issues(api_key, completed_state_id)
    print(f"{len(issues)} issues in {FROM_STATUS}.")

    closed = 0

    for issue in issues:
        if dry_run:
            print(f"would close {issue['identifier']}: {issue['title']}")
        elif close_issue(api_key, issue, closed_state_id):
            print(f"closed {issue['identifier']}: {issue['title']}")
            closed += 1

    if dry_run:
        print(f"would close {len(issues)}.")

        return 0

    failed = len(issues) - closed
    print(f"closed {closed} of {len(issues)}, {failed} failed.")

    return 1 if failed else 0


def main() -> int:
    arguments = parse_arguments()
    api_key = os.environ.get("LINEAR_API_KEY")

    if not api_key:
        print("LINEAR_API_KEY is not set", file=sys.stderr)

        return 1

    try:
        return close_all(api_key, arguments.dry_run)
    except RuntimeError as error:
        print(error, file=sys.stderr)

        return 1


if __name__ == "__main__":
    sys.exit(main())
