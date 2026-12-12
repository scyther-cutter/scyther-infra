#!/bin/sh
set -eu
org=${ORG:-scyther-cutter}
repos=${REPOS:-"scyther-worker scyther-notification scyther-api scyther-web scyther-chart scyther-infra"}

aws sts get-caller-identity >/dev/null

for repo in $repos; do
  if ! gh api "repos/$org/$repo" >/dev/null 2>&1; then
    echo "$repo: não existe, pulado"
    continue
  fi
  for name in aws_access_key_id aws_secret_access_key aws_session_token; do
    aws configure get "$name" | gh secret set "$(echo "$name" | tr a-z A-Z)" -R "$org/$repo"
  done
  echo "$repo: credenciais da sessão gravadas"
done

if [ -f backend.hcl ]; then
  bucket=$(sed -n 's/^bucket *= *"\(.*\)"/\1/p' backend.hcl)
  gh variable set TF_STATE_BUCKET -R "$org/scyther-infra" --body "$bucket"
  echo "scyther-infra: TF_STATE_BUCKET=$bucket"
fi
