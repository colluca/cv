#!/usr/bin/env python3
"""
Measure your open-source GitHub contributions, across your ENTIRE account
history (not just "recent" activity), via subcommands:

    repos    <username>   List public repos you've contributed to
    commits  <username>   Count commits you've authored
    prs      <username>   Count pull requests you've authored
    all      <username>   Run all of the above; with --json, dumps a single
                           object whose keys ("repos", "commits", "prs")
                           mirror this subcommand hierarchy

All four query GitHub's search index directly rather than the GraphQL
`repositoriesContributedTo` connection, which GitHub's own docs describe as
covering only "recent" contributions (in practice it can silently miss
older ones).

GitHub's search API caps any single query at 1000 results, and for a
long-lived, active account a single "author:<user>" query can easily blow
past that — silently dropping matches the 1000-result window didn't happen
to include. To guarantee full coverage regardless of activity volume, every
query is recursively split into date sub-ranges (bisecting further whenever
a sub-range's count still exceeds 1000) until each leaf range is guaranteed
to return every matching item. This trades more API calls for completeness.
Search requests are paced and GitHub's rate limits are waited out rather
than treated as errors, so a full-history run can take several minutes.

Setup (dependencies are declared in the repo's pyproject.toml and managed
with uv; `uv run` creates the environment on first use):
    export GITHUB_TOKEN=ghp_xxx   # a Personal Access Token, no special scopes needed
                                    # for public data (classic PAT with no scopes, or
                                    # fine-grained PAT with "Public repositories" access)

Usage:
    uv run scripts/github_contributions.py repos <username>
    uv run scripts/github_contributions.py repos <username> --merged-only --json out.json
    uv run scripts/github_contributions.py commits <username> --exclude-namespace <username> --by-repo
    uv run scripts/github_contributions.py prs <username> --merged-only --by-repo
    uv run scripts/github_contributions.py all <username> --json out.json
"""

import argparse
import json
import os
import sys
import time
from collections import Counter
from datetime import date, timedelta

import requests

GITHUB_API_URL = "https://api.github.com"
GITHUB_GRAPHQL_URL = f"{GITHUB_API_URL}/graphql"
GITHUB_COMMIT_SEARCH_URL = f"{GITHUB_API_URL}/search/commits"
SEARCH_RESULT_CAP = 1000  # hard limit enforced by GitHub's search API

# Rate limiting. The REST search API allows 30 requests/minute, and bursts
# can also trip GitHub's undisclosed "secondary" limits, so search requests
# are spaced out, and rate-limited responses are retried after a wait.
MIN_SEARCH_INTERVAL = 2.0  # seconds between REST search requests
MAX_RATE_LIMIT_RETRIES = 5
MAX_RATE_LIMIT_BACKOFF = 300  # seconds

SEARCH_ISSUE_COUNT_QUERY = """
query($q: String!) {
  search(query: $q, type: ISSUE) {
    issueCount
  }
}
"""

SEARCH_ISSUE_NODES_QUERY_TEMPLATE = """
query($q: String!, $cursor: String) {{
  search(query: $q, type: ISSUE, first: 100, after: $cursor) {{
    pageInfo {{
      hasNextPage
      endCursor
    }}
    nodes {{
      ... on {entity} {{
        repository {{
          nameWithOwner
          url
          description
          isFork
          isArchived
          stargazerCount
          primaryLanguage {{
            name
          }}
        }}
      }}
    }}
  }}
}}
"""


# --------------------------------------------------------------------------
# Low-level helpers
# --------------------------------------------------------------------------


def _rate_limit_delay(resp, attempt):
    """Seconds to wait before retrying `resp`, or None if it was not rate
    limited. Follows GitHub's guidance: honor Retry-After; if the primary
    limit is exhausted, wait until it resets; otherwise (secondary limit)
    wait at least a minute, backing off exponentially."""
    if resp.status_code not in (403, 429):
        return None
    retry_after = resp.headers.get("Retry-After")
    if retry_after is not None:
        return float(retry_after)
    if resp.headers.get("X-RateLimit-Remaining") == "0":
        reset = float(resp.headers.get("X-RateLimit-Reset", time.time() + 60))
        return max(reset - time.time(), 0) + 1
    if "rate limit" in resp.text.lower():
        return min(60 * 2**attempt, MAX_RATE_LIMIT_BACKOFF)
    return None  # a genuine 403 (e.g. missing permissions): don't retry


class GitHubSession(requests.Session):
    """A requests.Session that paces REST search requests and waits out
    GitHub's rate limits (primary and secondary) instead of failing on
    them. A response still rate limited after MAX_RATE_LIMIT_RETRIES is
    returned as-is, for the caller's raise_for_status() to report."""

    def __init__(self):
        super().__init__()
        self._last_search = 0.0

    def request(self, method, url, *args, **kwargs):
        attempt = 0
        while True:
            if "/search/" in url:
                wait = self._last_search + MIN_SEARCH_INTERVAL - time.monotonic()
                if wait > 0:
                    time.sleep(wait)
                self._last_search = time.monotonic()

            resp = super().request(method, url, *args, **kwargs)
            delay = _rate_limit_delay(resp, attempt)
            if delay is None or attempt == MAX_RATE_LIMIT_RETRIES:
                return resp
            attempt += 1
            print(
                f"Rate limited by GitHub; retrying in {delay:.0f}s "
                f"(attempt {attempt}/{MAX_RATE_LIMIT_RETRIES})...",
                file=sys.stderr,
            )
            time.sleep(delay)


def make_session(token):
    session = GitHubSession()
    session.headers.update(
        {
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github+json",
        }
    )
    return session


def _warn_partial_errors(payload):
    """Print a one-line warning per distinct message for non-fatal GraphQL
    errors (e.g. an org blocking access via long-lived classic PATs)."""
    errors = payload.get("errors")
    if not errors:
        return
    seen = set()
    for err in errors:
        msg = err.get("message", "")
        if msg not in seen:
            seen.add(msg)
            print(f"Warning: {msg}", file=sys.stderr)


def get_account_created_date(session, username):
    resp = session.get(f"{GITHUB_API_URL}/users/{username}")
    resp.raise_for_status()
    return resp.json()["created_at"][:10]  # "YYYY-MM-DDTHH:MM:SSZ" -> "YYYY-MM-DD"


# --------------------------------------------------------------------------
# Date-bisection: guarantees full coverage past GitHub's 1000-result cap
# --------------------------------------------------------------------------


def date_windows(count_fn, start, end):
    """Recursively split [start, end] (inclusive, ISO date strings) into
    sub-ranges each guaranteed to have <=1000 matches per count_fn, so every
    match can be retrieved via plain pagination. Yields (start, end, count).
    A single day that itself exceeds 1000 is yielded as-is (irreducible) —
    the caller is responsible for warning about a possible undercount."""
    count = count_fn(start, end)
    if count == 0:
        return
    if count <= SEARCH_RESULT_CAP or start == end:
        yield (start, end, count)
        return

    start_d = date.fromisoformat(start)
    end_d = date.fromisoformat(end)
    mid_d = start_d + (end_d - start_d) // 2
    yield from date_windows(count_fn, start, mid_d.isoformat())
    next_d = mid_d + timedelta(days=1)
    if next_d <= end_d:
        yield from date_windows(count_fn, next_d.isoformat(), end)


def run_full_history_search(count_fn, page_fn, start, end):
    for w_start, w_end, count in date_windows(count_fn, start, end):
        page_fn(w_start, w_end, count)


# --------------------------------------------------------------------------
# GraphQL search (issues/PRs/reviews)
# --------------------------------------------------------------------------


def make_graphql_count_fn(session, base_query, date_qualifier):
    def count_fn(start, end):
        q = f"{base_query} {date_qualifier}:{start}..{end}"
        resp = session.post(
            GITHUB_GRAPHQL_URL,
            json={"query": SEARCH_ISSUE_COUNT_QUERY, "variables": {"q": q}},
        )
        resp.raise_for_status()
        payload = resp.json()
        _warn_partial_errors(payload)
        if payload.get("data") is None:
            raise RuntimeError(f"GitHub API error: {payload['errors']}")
        return payload["data"]["search"]["issueCount"]

    return count_fn


def make_graphql_page_fn(session, base_query, date_qualifier, entity, on_node):
    """on_node(node) is called for every raw search result node (which may
    be falsy if that node errored out, e.g. an org's PAT policy)."""
    query = SEARCH_ISSUE_NODES_QUERY_TEMPLATE.format(entity=entity)

    def page_fn(start, end, count):
        q = f"{base_query} {date_qualifier}:{start}..{end}"
        cursor = None
        fetched = 0

        while True:
            resp = session.post(
                GITHUB_GRAPHQL_URL,
                json={"query": query, "variables": {"q": q, "cursor": cursor}},
            )
            resp.raise_for_status()
            payload = resp.json()
            _warn_partial_errors(payload)
            if payload.get("data") is None:
                raise RuntimeError(f"GitHub API error: {payload['errors']}")

            connection = payload["data"]["search"]
            for node in connection["nodes"]:
                fetched += 1
                on_node(node)

            if connection["pageInfo"]["hasNextPage"] and fetched < SEARCH_RESULT_CAP:
                cursor = connection["pageInfo"]["endCursor"]
            else:
                break

        if count > SEARCH_RESULT_CAP:
            print(
                f"Warning: {count} results on {start} for query '{base_query}' "
                f"exceed the {SEARCH_RESULT_CAP}-result search cap and could not "
                "be split further (single day) — some results from that day may "
                "be missing.",
                file=sys.stderr,
            )

    return page_fn


# --------------------------------------------------------------------------
# REST commit search
# --------------------------------------------------------------------------


def make_commit_count_fn(session, username):
    def count_fn(start, end):
        resp = session.get(
            GITHUB_COMMIT_SEARCH_URL,
            params={"q": f"author:{username} author-date:{start}..{end}", "per_page": 1},
        )
        resp.raise_for_status()
        return resp.json()["total_count"]

    return count_fn


def make_commit_page_fn(session, username, on_item):
    """on_item(item) is called for every raw commit search result item."""

    def page_fn(start, end, count):
        page = 1
        fetched = 0

        while True:
            resp = session.get(
                GITHUB_COMMIT_SEARCH_URL,
                params={
                    "q": f"author:{username} author-date:{start}..{end}",
                    "per_page": 100,
                    "page": page,
                },
            )
            resp.raise_for_status()
            items = resp.json().get("items", [])
            fetched += len(items)
            for item in items:
                on_item(item)

            if len(items) < 100 or page >= 10 or fetched >= SEARCH_RESULT_CAP:
                break
            page += 1

        if count > SEARCH_RESULT_CAP:
            print(
                f"Warning: {count} commits on {start} exceed the "
                f"{SEARCH_RESULT_CAP}-result search cap and could not be split "
                "further (single day) — some commits from that day may be missing.",
                file=sys.stderr,
            )

    return page_fn


# --------------------------------------------------------------------------
# Shared filtering
# --------------------------------------------------------------------------


def _passes_filters(name_with_owner, is_fork, include_forks, exclude_namespaces):
    if is_fork and not include_forks:
        return False
    if name_with_owner.split("/")[0] in exclude_namespaces:
        return False
    return True


# --------------------------------------------------------------------------
# repos subcommand: distinct repos with metadata
# --------------------------------------------------------------------------


def collect_repos(username, token, include_forks, merged_only):
    session = make_session(token)
    start = get_account_created_date(session, username)
    end = date.today().isoformat()
    results = {}

    def keep(name_with_owner, is_fork):
        return _passes_filters(name_with_owner, is_fork, include_forks, exclude_namespaces={username})

    def graphql_on_node(node):
        if not node:
            return
        repo = node.get("repository")
        if repo is None or not keep(repo["nameWithOwner"], repo["isFork"]):
            return
        results[repo["nameWithOwner"]] = repo

    if merged_only:
        sources = [(f"author:{username} type:pr is:merged", "created", "PullRequest")]
    else:
        sources = [
            (f"author:{username} type:pr", "created", "PullRequest"),
            (f"author:{username} type:issue", "created", "Issue"),
            (f"reviewed-by:{username} type:pr", "created", "PullRequest"),
        ]

    for base_query, date_qualifier, entity in sources:
        count_fn = make_graphql_count_fn(session, base_query, date_qualifier)
        page_fn = make_graphql_page_fn(session, base_query, date_qualifier, entity, graphql_on_node)
        run_full_history_search(count_fn, page_fn, start, end)

    if not merged_only:
        def commit_on_item(item):
            repo = item.get("repository")
            if repo is None:
                return
            name_with_owner = repo["full_name"]
            is_fork = repo.get("fork", False)
            if not keep(name_with_owner, is_fork):
                return
            results[name_with_owner] = {
                "nameWithOwner": name_with_owner,
                "url": repo["html_url"],
                "description": repo.get("description"),
                "isFork": is_fork,
                "isArchived": repo.get("archived", False),
                "stargazerCount": repo.get("stargazers_count", 0),
                "primaryLanguage": (
                    {"name": repo["language"]} if repo.get("language") else None
                ),
            }

        count_fn = make_commit_count_fn(session, username)
        page_fn = make_commit_page_fn(session, username, commit_on_item)
        run_full_history_search(count_fn, page_fn, start, end)

    return sorted(results.values(), key=lambda r: r["stargazerCount"], reverse=True)


def print_repos(username, repos, merged_only):
    if not repos:
        print("No contributed repositories found.")
        return

    verb = "have a merged PR in" if merged_only else "contributed to"
    print(f"Found {len(repos)} public repo(s) that {username} {verb}:\n")
    for repo in repos:
        lang = repo["primaryLanguage"]["name"] if repo["primaryLanguage"] else "—"
        archived = " [archived]" if repo["isArchived"] else ""
        print(f"- {repo['nameWithOwner']}{archived}  (★ {repo['stargazerCount']}, {lang})")
        if repo["description"]:
            print(f"    {repo['description']}")
        print(f"    {repo['url']}")


def run_repos(args, token):
    repos = collect_repos(args.username, token, args.include_forks, args.merged_only)
    print_repos(args.username, repos, args.merged_only)

    if args.json:
        with open(args.json, "w") as f:
            json.dump(repos, f, indent=2)
        print(f"\nWrote raw results to {args.json}")


# --------------------------------------------------------------------------
# commits subcommand: tally per repo
# --------------------------------------------------------------------------


def tally_commits(username, token, include_forks, exclude_namespaces):
    session = make_session(token)
    start = get_account_created_date(session, username)
    end = date.today().isoformat()
    counts = Counter()

    def on_item(item):
        repo = item.get("repository")
        if repo is None:
            counts["(unknown repo)"] += 1
            return
        name_with_owner = repo["full_name"]
        is_fork = repo.get("fork", False)
        if not _passes_filters(name_with_owner, is_fork, include_forks, exclude_namespaces):
            return
        counts[name_with_owner] += 1

    count_fn = make_commit_count_fn(session, username)
    page_fn = make_commit_page_fn(session, username, on_item)
    run_full_history_search(count_fn, page_fn, start, end)
    return counts


def print_count(username, total, counts, kind_desc, exclude_namespaces, by_repo):
    scope = f" (excluding {', '.join(sorted(exclude_namespaces))})" if exclude_namespaces else ""
    print(f"{username} has authored {total} {kind_desc}{scope}")

    if by_repo:
        print()
        for name, n in counts.most_common():
            print(f"- {name}: {n}")


def run_commits(args, token):
    exclude_namespaces = set(args.exclude_namespace)
    counts = tally_commits(args.username, token, args.include_forks, exclude_namespaces)
    total = sum(counts.values())
    print_count(args.username, total, counts, "commit(s)", exclude_namespaces, args.by_repo)

    if args.json:
        with open(args.json, "w") as f:
            json.dump({"total": total, "by_repo": dict(counts.most_common())}, f, indent=2)
        print(f"\nWrote raw results to {args.json}")


# --------------------------------------------------------------------------
# prs subcommand: tally per repo
# --------------------------------------------------------------------------


def tally_prs(username, token, include_forks, exclude_namespaces, merged_only):
    session = make_session(token)
    start = get_account_created_date(session, username)
    end = date.today().isoformat()
    counts = Counter()

    def on_node(node):
        if not node:
            return
        repo = node.get("repository")
        if repo is None:
            return
        if not _passes_filters(repo["nameWithOwner"], repo["isFork"], include_forks, exclude_namespaces):
            return
        counts[repo["nameWithOwner"]] += 1

    base_query = f"author:{username} type:pr" + (" is:merged" if merged_only else "")
    count_fn = make_graphql_count_fn(session, base_query, "created")
    page_fn = make_graphql_page_fn(session, base_query, "created", "PullRequest", on_node)
    run_full_history_search(count_fn, page_fn, start, end)
    return counts


def run_prs(args, token):
    exclude_namespaces = set(args.exclude_namespace)
    counts = tally_prs(args.username, token, args.include_forks, exclude_namespaces, args.merged_only)
    total = sum(counts.values())
    kind = "merged pull request(s)" if args.merged_only else "pull request(s)"
    print_count(args.username, total, counts, kind, exclude_namespaces, args.by_repo)

    if args.json:
        with open(args.json, "w") as f:
            json.dump({"total": total, "by_repo": dict(counts.most_common())}, f, indent=2)
        print(f"\nWrote raw results to {args.json}")


# --------------------------------------------------------------------------
# all subcommand: runs repos + commits + prs, JSON hierarchy mirrors the
# subcommand hierarchy: {"repos": [...], "commits": {...}, "prs": {...}}
# --------------------------------------------------------------------------


def run_all(args, token):
    exclude_namespaces = set(args.exclude_namespace)

    repos = collect_repos(args.username, token, args.include_forks, args.merged_only)
    print_repos(args.username, repos, args.merged_only)

    print()
    commit_counts = tally_commits(args.username, token, args.include_forks, exclude_namespaces)
    commit_total = sum(commit_counts.values())
    print_count(args.username, commit_total, commit_counts, "commit(s)", exclude_namespaces, args.by_repo)

    print()
    pr_counts = tally_prs(args.username, token, args.include_forks, exclude_namespaces, args.merged_only)
    pr_total = sum(pr_counts.values())
    pr_kind = "merged pull request(s)" if args.merged_only else "pull request(s)"
    print_count(args.username, pr_total, pr_counts, pr_kind, exclude_namespaces, args.by_repo)

    if args.json:
        result = {
            "repos": repos,
            "commits": {"total": commit_total, "by_repo": dict(commit_counts.most_common())},
            "prs": {"total": pr_total, "by_repo": dict(pr_counts.most_common())},
        }
        with open(args.json, "w") as f:
            json.dump(result, f, indent=2)
        print(f"\nWrote raw results to {args.json}")


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------


def build_parser():
    common = argparse.ArgumentParser(add_help=False)
    common.add_argument("username", help="GitHub username")
    common.add_argument(
        "--include-forks",
        action="store_true",
        help="Include repos you contributed to via a fork (excluded by default)",
    )
    common.add_argument(
        "--json",
        metavar="FILE",
        help="Also write the raw results to this JSON file",
    )

    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    repos_parser = subparsers.add_parser(
        "repos", parents=[common], help="List public repos contributed to"
    )
    repos_parser.add_argument(
        "--merged-only",
        action="store_true",
        help="Only include repos where you have at least one merged PR "
        "(excludes repos where your only contribution was an issue, review, "
        "commit, or an open/closed-unmerged PR)",
    )
    repos_parser.set_defaults(run=run_repos)

    commits_parser = subparsers.add_parser(
        "commits", parents=[common], help="Count commits authored"
    )
    commits_parser.add_argument(
        "--exclude-namespace",
        action="append",
        default=[],
        metavar="OWNER",
        help="Exclude repos under this GitHub user/org namespace (e.g. your "
        "own username, or an org you're a member/maintainer of). Repeatable, "
        "e.g. --exclude-namespace colluca --exclude-namespace pulp-platform",
    )
    commits_parser.add_argument(
        "--by-repo", action="store_true", help="Break down the count per repo"
    )
    commits_parser.set_defaults(run=run_commits)

    prs_parser = subparsers.add_parser(
        "prs", parents=[common], help="Count pull requests authored"
    )
    prs_parser.add_argument(
        "--exclude-namespace",
        action="append",
        default=[],
        metavar="OWNER",
        help="Exclude repos under this GitHub user/org namespace (e.g. your "
        "own username, or an org you're a member/maintainer of). Repeatable, "
        "e.g. --exclude-namespace colluca --exclude-namespace pulp-platform",
    )
    prs_parser.add_argument(
        "--merged-only", action="store_true", help="Only count merged PRs"
    )
    prs_parser.add_argument(
        "--by-repo", action="store_true", help="Break down the count per repo"
    )
    prs_parser.set_defaults(run=run_prs)

    all_parser = subparsers.add_parser(
        "all",
        parents=[common],
        help="Run repos + commits + prs together; with --json, dumps a combined "
        "object whose keys ('repos', 'commits', 'prs') mirror this subcommand "
        "hierarchy",
    )
    all_parser.add_argument(
        "--merged-only",
        action="store_true",
        help="Applies to both repos (only merged-PR repos) and prs (only count "
        "merged PRs)",
    )
    all_parser.add_argument(
        "--exclude-namespace",
        action="append",
        default=[],
        metavar="OWNER",
        help="Exclude repos under this GitHub user/org namespace, for the "
        "commits and prs counts (repos always excludes your own namespace). "
        "Repeatable, e.g. --exclude-namespace colluca --exclude-namespace "
        "pulp-platform",
    )
    all_parser.add_argument(
        "--by-repo", action="store_true", help="Break down commit/PR counts per repo"
    )
    all_parser.set_defaults(run=run_all)

    return parser


def main():
    parser = build_parser()
    args = parser.parse_args()

    token = os.environ.get("GITHUB_TOKEN")
    if not token:
        print(
            "Error: set the GITHUB_TOKEN environment variable to a GitHub "
            "Personal Access Token (no scopes needed for public data).",
            file=sys.stderr,
        )
        sys.exit(1)

    args.run(args, token)


if __name__ == "__main__":
    main()
