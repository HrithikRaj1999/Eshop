# Eshop — root Makefile.
# Local dev runs everything on one machine via docker-compose.
# The cloud fleet (10 ephemeral Hetzner VPS) lives in infra/terraform/.

.PHONY: help dev down lint test build infra-plan infra-up infra-down infra-ssh

help:
	@echo "Local dev:"
	@echo "  dev         - docker compose up (all services + Redis/RabbitMQ/ES/Kibana/Mailhog)"
	@echo "  down        - docker compose down"
	@echo "  lint        - golangci-lint + frontend lint"
	@echo "  test        - go test ./... + frontend test"
	@echo "  build       - build all service images"
	@echo "Cloud fleet (Hetzner, ephemeral — bills hourly while up):"
	@echo "  infra-plan  - terraform plan"
	@echo "  infra-up    - terraform apply (START billing)"
	@echo "  infra-down  - terraform destroy (STOP billing) — run when done"
	@echo "  infra-ssh   - print per-box SSH commands"

# --- local dev ---
dev:
	docker compose -f infra/docker-compose.yml up -d

down:
	docker compose -f infra/docker-compose.yml down

lint:
	golangci-lint run ./...
	cd frontend && pnpm lint

test:
	go test ./...
	cd frontend && pnpm test

build:
	@for svc in gateway identity catalog cart order inventory postpurchase notification audit; do \
		docker build -t eshop/$$svc:dev -f services/$$svc/Dockerfile . ; \
	done

# --- cloud fleet (delegates to infra/terraform/Makefile) ---
infra-plan:
	$(MAKE) -C infra/terraform plan

infra-up:
	$(MAKE) -C infra/terraform up

infra-down:
	$(MAKE) -C infra/terraform down

infra-ssh:
	$(MAKE) -C infra/terraform ssh
