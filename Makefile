.PHONY: help install lint test helm-lint render validate check up down

CHART := charts/pulse-api
K8S_VERSION ?= 1.34.0

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-10s %s\n", $$1, $$2}'

install: ## Python virtualenv for app tests
	python3 -m venv .venv && .venv/bin/pip install -r requirements-dev.txt

lint: ## Ruff + yamllint
	.venv/bin/ruff check . && .venv/bin/ruff format --check . && yamllint -s .

test: ## App unit tests
	.venv/bin/pytest

helm-lint: ## helm lint with every values file
	helm lint --strict $(CHART)
	helm lint --strict $(CHART) -f environments/dev.yaml
	helm lint --strict $(CHART) -f environments/prod.yaml

render: ## Render manifests into rendered/ for review
	mkdir -p rendered
	helm template pulse-api $(CHART) -f environments/dev.yaml > rendered/dev.yaml
	helm template pulse-api $(CHART) -f environments/prod.yaml > rendered/prod.yaml

validate: render ## Check rendered manifests against the Kubernetes API schemas
	kubeconform -strict -summary -kubernetes-version $(K8S_VERSION) rendered/dev.yaml rendered/prod.yaml

check: helm-lint validate ## All chart checks (no cluster needed)

up: ## Build image, start kind, install chart, run helm test
	./scripts/kind-up.sh

down: ## Delete the kind cluster
	./scripts/kind-down.sh
