#!/usr/bin/env python3
"""Move every Shuck issue in Completed to Closed once a release is verified in production.

Run with --dry-run first to list what would move; LINEAR_API_KEY must be set.
"""

import json
import os
import sys
import urllib.error
import urllib.request

API_URL = "https://api.linear.app/graphql"
TEAM_KEY = "SH"
FROM_STATUS = "Completed"
TO_STATUS = "Closed"

STATES_QUERY = """
query($team: String!) {
  workflowStates(filter: { team: { key: { eq: $team } } }) { nodes { id name } }
}
"""

ISSUES_QUERY = """
query($team: String!, $status: String!, $after: String) {
  issues(
    first: 100,
    after: $after,
    filter: { team: { key: { eq: $team } }, state: { name: { eq: $status } } }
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
    except (OSError, ValueError) as error:
        raise RuntimeError(f"Linear request failed: {error}") from error

    if not isinstance(payload, dict) or payload.get("errors") or payload.get("data") is None:
        raise RuntimeError(f"Linear returned an unusable response: {payload}")

    return payload["data"]


def find_state_id(api_key: str, name: str) -> str:
    states = post_graphql(api_key, STATES_QUERY, {"team": TEAM_KEY})["workflowStates"]["nodes"]

    for state in states:
        if state["name"] == name:
            return state["id"]

    raise RuntimeError(f"No '{name}' status on team {TEAM_KEY}")


def find_completed_issues(api_key: str) -> list[dict]:
    issues: list[dict] = []
    cursor = None

    while True:
        variables = {"team": TEAM_KEY, "status": FROM_STATUS, "after": cursor}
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


def main() -> int:
    dry_run = "--dry-run" in sys.argv[1:]
    api_key = os.environ.get("LINEAR_API_KEY")

    if not api_key:
        print("LINEAR_API_KEY is not set", file=sys.stderr)

        return 1

    closed_state_id = find_state_id(api_key, TO_STATUS)
    issues = find_completed_issues(api_key)
    print(f"{len(issues)} issues in {FROM_STATUS}.")

    failures = 0

    for issue in issues:
        if dry_run:
            print(f"would close {issue['identifier']}: {issue['title']}")
            continue

        if close_issue(api_key, issue, closed_state_id):
            print(f"closed {issue['identifier']}: {issue['title']}")
        else:
            failures += 1

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
