# Local shortcuts. Usage: make plan ENV=dev BUCKET=tap-tfstate-123456789012
ENV    ?= dev
BUCKET ?=
ROOTS  := modules/vpc modules/eks modules/github-oidc bootstrap platform

.PHONY: fmt validate test lint scan check init plan apply destroy

fmt:
	terraform fmt -recursive

validate:
	@for d in $(ROOTS); do terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d validate || exit 1; done

test:
	terraform -chdir=modules/vpc test

lint:
	tflint --init --config "$(CURDIR)/.tflint.hcl"
	tflint --recursive --config "$(CURDIR)/.tflint.hcl"

scan:
	checkov --directory . --config-file .checkov.yaml

check: fmt validate test lint scan

init:
	@test -n "$(BUCKET)" || (echo "Set BUCKET=<state bucket name>" && exit 1)
	terraform -chdir=platform init -reconfigure -backend-config=../environments/$(ENV)/backend.hcl -backend-config="bucket=$(BUCKET)"

plan: init
	terraform -chdir=platform plan -var-file=../environments/$(ENV)/terraform.tfvars -out=tfplan

apply:
	terraform -chdir=platform apply tfplan

destroy: init
	terraform -chdir=platform destroy -var-file=../environments/$(ENV)/terraform.tfvars
