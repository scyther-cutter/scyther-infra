#!/bin/sh
set -u
namespace=${NAMESPACE:-scyther}
release=${RELEASE:-scyther}
cluster=$(terraform output -raw cluster_name)
region=${AWS_REGION:-$(aws configure get region || echo us-east-1)}

helm uninstall "$release" -n "$namespace" --wait || true
kubectl -n "$namespace" delete pvc --all --wait || true
helm uninstall traefik -n traefik --wait || true

echo "waiting for the ingress NLB to be removed..."
for _ in $(seq 1 60); do
  arns=$(aws elbv2 describe-load-balancers --region "$region" --query 'LoadBalancers[].LoadBalancerArn' --output text)
  left=0
  for arn in $arns; do
    if aws elbv2 describe-tags --region "$region" --resource-arns "$arn" \
      --query "TagDescriptions[].Tags[?Key=='kubernetes.io/cluster/$cluster']" --output text | grep -q .; then
      left=1
    fi
  done
  [ "$left" = 0 ] && echo "ok" && exit 0
  sleep 10
done
echo "the NLB still exists; remove it in the console before terraform destroy" >&2
exit 1
