#!/bin/sh
set -eu
region=${REGION:-us-east-1}
account=$(aws sts get-caller-identity --query Account --output text)
bucket=${STATE_BUCKET:-scyther-tfstate-$account}

if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
  echo "$bucket already exists"
else
  if [ "$region" = us-east-1 ]; then
    aws s3api create-bucket --bucket "$bucket" --region "$region" >/dev/null
  else
    aws s3api create-bucket --bucket "$bucket" --region "$region" \
      --create-bucket-configuration LocationConstraint="$region" >/dev/null
  fi
  aws s3api put-public-access-block --bucket "$bucket" --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  aws s3api put-bucket-versioning --bucket "$bucket" --versioning-configuration Status=Enabled
  echo "$bucket created"
fi

printf 'bucket       = "%s"\nkey          = "scyther/terraform.tfstate"\nregion       = "%s"\nuse_lockfile = true\n' \
  "$bucket" "$region" > backend.hcl
echo "backend.hcl written"
