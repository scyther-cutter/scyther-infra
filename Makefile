NAMESPACE ?= scyther
RELEASE ?= scyther
CHART_REPO ?= scyther-cutter/scyther-chart

.PHONY: state init fmt validate lint plan apply values chart-secret kubeconfig destroy github-setup github-secrets

state:
	scripts/state-bucket.sh

github-setup:
	scripts/github-setup.sh

github-secrets:
	scripts/github-secrets.sh

init:
	terraform init -backend-config=backend.hcl

fmt:
	terraform fmt -recursive

validate:
	terraform fmt -check -recursive
	terraform init -backend=false -input=false >/dev/null
	terraform validate

lint:
	tflint --init
	tflint

plan:
	terraform plan -out=scyther.tfplan

apply:
	terraform apply scyther.tfplan

kubeconfig:
	$$(terraform output -raw kubeconfig_command)

values:
	terraform output -raw helm_values > values-aws.local.yaml
	@echo "values-aws.local.yaml written (it holds passwords: do not commit it)"

chart-secret:
	terraform output -raw helm_values | gh secret set HELM_VALUES_AWS -R $(CHART_REPO)

# The volumes and the NLB are created by the cluster, outside the state: without removing them first,
# the destroy hits the VPC ENIs and the EBS volumes keep billing.
destroy: kubeconfig
	NAMESPACE=$(NAMESPACE) RELEASE=$(RELEASE) scripts/pre-destroy.sh
	terraform destroy
