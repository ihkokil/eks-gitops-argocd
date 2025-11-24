#!/usr/bin/env bash
set -euo pipefail

# ArgoCD UI Port-Forward Helper
# Port forwards localhost:8080 to argocd-server service in Kubernetes

PORT="${1:-8080}"
NAMESPACE="argocd"

echo "==> Checking connection to Kubernetes cluster..."
if ! kubectl cluster-info >/dev/null 2>&1; then
    echo "ERROR: Unable to connect to Kubernetes cluster. Ensure kubeconfig is active."
    exit 1
fi

echo "==> Starting port-forward to service/argocd-server on https://localhost:${PORT}..."
echo "    Press Ctrl+C to terminate port forwarding."
echo "=================================================================="

kubectl port-forward svc/argocd-server -n "${NAMESPACE}" "${PORT}:443"
