#!/usr/bin/env bash
# Build the image, start a local kind cluster and install the chart.
# Needs: docker, kind, kubectl, helm.
set -euo pipefail
cd "$(dirname "$0")/.."

CLUSTER=pulse-api
RELEASE=pulse-api
NAMESPACE=pulse-api

if ! kind get clusters | grep -qx "$CLUSTER"; then
  kind create cluster --config kind/cluster.yaml --wait 120s
fi
kubectl config use-context "kind-${CLUSTER}" >/dev/null

docker build -t pulse-api:local --build-arg APP_VERSION=local .
kind load docker-image pulse-api:local --name "$CLUSTER"

helm upgrade --install "$RELEASE" charts/pulse-api \
  --namespace "$NAMESPACE" --create-namespace \
  --values environments/dev.yaml \
  --wait --timeout 3m

helm test "$RELEASE" --namespace "$NAMESPACE"

echo
echo "App is up:"
curl -fsS http://localhost:8080/ && echo
