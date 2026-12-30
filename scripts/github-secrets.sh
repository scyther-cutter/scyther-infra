#!/bin/sh
set -eu
org=${ORG:-scyther-cutter}
repos=${REPOS:-"scyther-worker scyther-notification scyther-api scyther-web scyther-chart scyther-infra"}

aws sts get-caller-identity >/dev/null

for repo in $repos; do
  if ! gh api "repos/$org/$repo" >/dev/null 2>&1; then
    echo "$repo: does not exist, skipped"
    continue
  fi
  for name in aws_access_key_id aws_secret_access_key aws_session_token; do
    aws configure get "$name" | gh secret set "$(echo "$name" | tr a-z A-Z)" -R "$org/$repo"
  done
  echo "$repo: session credentials written"
done

if [ -f backend.hcl ]; then
  bucket=$(sed -n 's/^bucket *= *"\(.*\)"/\1/p' backend.hcl)
  # gh api instead of "gh variable set": older gh releases do not ship the variable command.
  gh api -X PATCH "repos/$org/scyther-infra/actions/variables/TF_STATE_BUCKET" -f name=TF_STATE_BUCKET -f value="$bucket" >/dev/null 2>&1 \
    || gh api -X POST "repos/$org/scyther-infra/actions/variables" -f name=TF_STATE_BUCKET -f value="$bucket" >/dev/null
  echo "scyther-infra: TF_STATE_BUCKET=$bucket"
fi
