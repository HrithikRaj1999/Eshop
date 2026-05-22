# Eshop multi-host learning stack — Hetzner Cloud via Terraform.
#
# These boxes bill until destroyed. The golden rule: `make up` to learn,
# `make down` the moment you stop. Powered-off Hetzner servers still bill —
# only destroy stops the meter.
#
# Prereq once per shell:
#   export TF_VAR_hcloud_token="<your hetzner cloud api token>"

.PHONY: help init fmt validate plan up down ssh refresh cost

help:
	@echo "init      - terraform init (first run / after provider change)"
	@echo "plan      - preview what will be created"
	@echo "up        - create all 10 boxes + network (START billing)"
	@echo "down      - DESTROY everything (STOP billing) — run when done"
	@echo "ssh       - print copy/paste SSH commands per box"
	@echo "fmt       - terraform fmt"
	@echo "validate  - terraform validate"

init:
	terraform init

fmt:
	terraform fmt -recursive

validate:
	terraform validate

plan:
	terraform plan

up:
	terraform apply -auto-approve
	@echo ""
	@echo ">>> Stack is UP and BILLING. Run 'make down' when you finish learning. <<<"

down:
	terraform destroy -auto-approve
	@echo ""
	@echo ">>> Stack destroyed. Billing stopped. Verify in Hetzner console. <<<"

ssh:
	terraform output ssh_targets

refresh:
	terraform refresh
