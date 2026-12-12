#!/bin/sh
set -eu
org=${ORG:-scyther-cutter}

protect() {
  repo=$1
  shift
  checks=$(printf '%s\n' "$@" | python3 -c 'import json,sys; print(json.dumps([{"context": c} for c in sys.stdin.read().split()]))')
  gh api -X PUT "repos/$org/$repo/branches/main/protection" --input - >/dev/null <<JSON
{
  "required_status_checks": {"strict": false, "checks": $checks},
  "enforce_admins": false,
  "required_pull_request_reviews": {"required_approving_review_count": 0},
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
  echo "$repo: main protegida ($*)"
}

for repo in scyther-chart scyther-infra; do
  gh api -X PUT "repos/$org/$repo/environments/academy" >/dev/null
  echo "$repo: environment academy"
done

protect scyther-worker quality contracts image
protect scyther-notification quality contracts image
protect scyther-chart chart compose
protect scyther-infra quality
protect scyther-docs
