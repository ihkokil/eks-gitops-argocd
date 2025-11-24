#!/usr/bin/env bash
set -euo pipefail

# Post-cluster ArgoCD setup & Initial GitOps Sync
# Usage: ./scripts/install-argocd.sh <environment> <region>

ENV="${1:-dev}"
REGION="${2:-us-east-1}"
CLUSTER_NAME="myapp-${ENV}-eks"

echo "==> Updating kubeconfig for EKS Cluster: ${CLUSTER_NAME} (${REGION})..."
aws eks update-kubeconfig --region "${REGION}" --name "${CLUSTER_NAME}"

echo "==> Verifying ArgoCD installation in argocd namespace..."
if ! kubectl get namespace argocd >/dev/null 2>&1; then
    echo "Creating namespace argocd..."
    kubectl create namespace argocd
fi

echo "==> Applying ArgoCD AppProjects..."
kubectl apply -f argocd/projects/dev-project.yaml
kubectl apply -f argocd/projects/prod-project.yaml

echo "==> Applying ArgoCD ApplicationSet..."
kubectl apply -f argocd/applicationset/myapp-applicationset.yaml

echo "==> Applying ArgoCD Applications..."
kubectl apply -f argocd/applications/dev-app.yaml
kubectl apply -f argocd/applications/prod-app.yaml

echo "==> Retrieving initial ArgoCD admin password..."
SECRET_NAME="${CLUSTER_NAME}-argocd-admin-password"
if PASS=$(aws secretsmanager get-secret-value --secret-id "${SECRET_NAME}" --query "SecretString" --output text 2>/dev/null); then
    echo "=================================================================="
    echo "ArgoCD Setup Completed Successfully!"
    echo "Username: admin"
    echo "Password: ${PASS}"
    echo "=================================================================="
else
    echo "==> Secret ${SECRET_NAME} not found in Secrets Manager. Fetching from Kubernetes secret..."
    PASS=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d || echo "Password not set or already deleted")
    echo "=================================================================="
    echo "ArgoCD Setup Completed!"
    echo "Username: admin"
    echo "Password: ${PASS}"
    echo "=================================================================="
fi
