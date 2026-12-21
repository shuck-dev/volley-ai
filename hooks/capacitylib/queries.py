"""The GraphQL queries the cycle-capacity hook sends to Linear."""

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
