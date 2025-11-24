#!/usr/bin/env bash
set -euo pipefail

# Full Stack Deployment Automation Script
# Usage: ./scripts/deploy.sh <env: dev|prod> <region: us-east-1>

ENV="${1:-dev}"
REGION="${2:-us-east-1}"

echo "=================================================================="
echo "Starting EKS GitOps Stack Deployment"
echo "Environment: ${ENV}"
echo "Region:      ${REGION}"
echo "=================================================================="

# Step 1: Bootstrap backend state if needed
echo "==> Step 1: Bootstrapping S3 and DynamoDB backend..."
./scripts/bootstrap.sh "${REGION}"

# Step 2: Provision Infrastructure via Terraform
echo "==> Step 2: Applying Terraform for environment [${ENV}]..."
cd "terraform/environments/${ENV}"
terraform init
terraform apply -auto-approve
cd - >/dev/null

# Step 3: Configure ArgoCD & Sync
echo "==> Step 3: Installing ArgoCD manifests into EKS..."
./scripts/install-argocd.sh "${ENV}" "${REGION}"

echo "=================================================================="
echo "Deployment Complete!"
echo "Run ./scripts/port-forward.sh to access ArgoCD UI."
echo "=================================================================="
