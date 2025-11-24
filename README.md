# Production-Grade EKS GitOps with ArgoCD

[![CI/CD Pipeline](https://github.com/YOUR_USERNAME/eks-gitops-argocd/actions/workflows/ci.yml/badge.svg)](https://github.com/YOUR_USERNAME/eks-gitops-argocd/actions/workflows/ci.yml)
[![Terraform Plan](https://github.com/YOUR_USERNAME/eks-gitops-argocd/actions/workflows/terraform-plan.yml/badge.svg)](https://github.com/YOUR_USERNAME/eks-gitops-argocd/actions/workflows/terraform-plan.yml)

A complete, production-ready GitOps repository implementing automated continuous integration and delivery on **Amazon EKS** using **ArgoCD**, **Helm**, **Terraform**, and keyless **GitHub Actions OIDC**.

---

## 🏗️ Architecture Overview

```
+-----------------------------------------------------------------------------------+
|                                  GITHUB REPOSITORY                                |
|   +-------------------+    +--------------------+    +------------------------+   |
|   |  app/src/main.go  |    |  helm/myapp/       |    |  argocd/applications/  |   |
|   +---------+---------+    +---------+----------+    +-----------+------------+   |
+-------------|------------------------|---------------------------|----------------+
              | (CI Build)             | (Git SHA update)          | (Git Watch)
              v                        v                           v
   +--------------------+    +--------------------+    +------------------------+
   |   Amazon ECR       |    |  values-dev.yaml   |    |    ArgoCD Controller   |
   | (Image Repository) |    |  (Image Tag)       |    |     (EKS Cluster)      |
   +--------------------+    +--------------------+    +-----------+------------+
                                                                   |
                                          +------------------------+------------------------+
                                          |                                                 |
                                          v (Auto Sync)                                     v (Manual Sync)
                               +--------------------+                            +--------------------+
                               |  myapp-dev (EKS)   |                            |  myapp-prod (EKS)  |
                               |  Replicas: 1-2     |                            |  Replicas: 3-10    |
                               +--------------------+                            +--------------------+
```

---

## 📁 Repository Structure

```
eks-gitops-argocd/
├── terraform/
│   ├── modules/
│   │   ├── eks/               # EKS cluster v1.29, Node Groups, OIDC & IRSA, Addons
│   │   ├── vpc/               # VPC, Public/Private Subnets, EKS Subnet Tags, NAT Gateways
│   │   └── ecr/               # ECR Repositories, Lifecycle Policies, Push Scan
│   ├── environments/
│   │   ├── dev/               # Dev Environment (t3.medium x2, Single NAT, Mutable Tags)
│   │   └── prod/              # Prod Environment (t3.large x3, Multi-AZ HA NAT, Immutable Tags)
│   └── bootstrap/             # Terraform Helm install of ArgoCD + Secrets Manager
├── app/
│   ├── src/
│   │   └── main.go            # Go HTTP Server with /, /health, and /ready endpoints
│   ├── Dockerfile             # Multi-stage scratch build with non-root user (uid 1000)
│   └── README.md
├── helm/
│   └── myapp/                 # Production Helm Chart (Deployment, SVC, Ingress, HPA, PDB)
│       ├── Chart.yaml
│       ├── values.yaml
│       ├── values-dev.yaml
│       ├── values-prod.yaml
│       └── templates/
├── argocd/
│   ├── projects/              # RBAC isolated AppProject manifests for dev and prod
│   ├── applications/          # Application manifests (Auto-sync dev, Manual prod)
│   └── applicationset/        # ApplicationSet managing all envs from single list generator
├── .github/
│   └── workflows/
│       ├── ci.yml             # Go Test -> OIDC AWS Login -> ECR Push -> Helm Value Update
│       ├── terraform-plan.yml # OIDC PR Plan Commenter
│       └── terraform-apply.yml# Automated Environment Applicator
├── scripts/
│   ├── bootstrap.sh           # Remote S3 state & DynamoDB lock table creator
│   ├── install-argocd.sh      # Cluster registration script & password fetcher
│   ├── port-forward.sh        # Quick ArgoCD UI access helper
│   └── deploy.sh              # Full stack end-to-end provisioner
├── docs/
│   └── gitops-flow.md         # Full specification of GitOps execution loop
├── .gitignore
└── README.md
```

---

## 🚀 Quick Start Guide

### Prerequisites
- **AWS CLI v2** configured with Administrator access
- **Terraform** `>= 1.5.0`
- **kubectl** `>= 1.29`
- **Helm** `>= 3.12`

### 1. Provision Infrastructure & ArgoCD

Run the single-command deployment automation script:

```bash
# Provision Dev Environment
./scripts/deploy.sh dev us-east-1

# Provision Prod Environment
./scripts/deploy.sh prod us-east-1
```

### 2. Access ArgoCD Dashboard

Run the port-forward helper:

```bash
./scripts/port-forward.sh
```

Navigate to `https://localhost:8080` and log in using:
- **Username:** `admin`
- **Password:** Outputted by `scripts/deploy.sh` (retrieved securely from AWS Secrets Manager).

---

## 🛠️ GitHub Repository & OIDC Setup

Execute the following commands to configure your GitHub repository with zero persistent AWS credentials:

```bash
# 1. Create the repository
gh repo create eks-gitops-argocd \
  --public \
  --description "GitOps-driven CI/CD on Amazon EKS using ArgoCD — automated dev deploys and manual prod promotion via Git, Helm, and GitHub Actions OIDC" \
  --clone

cd eks-gitops-argocd

# 2. Add repository topics
gh repo edit \
  --add-topic kubernetes \
  --add-topic eks \
  --add-topic argocd \
  --add-topic gitops \
  --add-topic helm \
  --add-topic terraform \
  --add-topic aws \
  --add-topic github-actions \
  --add-topic devops \
  --add-topic ci-cd

# 3. Set GitHub Secrets (Keyless OIDC)
gh secret set AWS_ROLE_ARN -b "arn:aws:iam::123456789012:role/github-actions-role"
gh secret set AWS_REGION -b "us-east-1"
gh secret set ECR_REGISTRY -b "123456789012.dkr.ecr.us-east-1.amazonaws.com"

# 4. Create GitHub Environments for Prod Approval Gates
gh api repos/:owner/:repo/environments/dev --method PUT
gh api repos/:owner/:repo/environments/prod \
  --method PUT \
  -f "reviewers[][type]=User" \
  -f "reviewers[][id]=YOUR_USER_ID"

# 5. Create Initial Tagged Release
gh release create v1.0.0 \
  --title "v1.0.0 — EKS GitOps with ArgoCD" \
  --notes "Complete GitOps platform on Amazon EKS with ArgoCD, Terraform modules, Helm charts, and OIDC CI/CD workflows."
```

---

## 🔒 Production Readiness & Best Practices

- ✅ **Keyless OIDC Auth** — Zero hardcoded AWS secrets in GitHub Actions.
- ✅ **IRSA Integration** — Fine-grained IAM roles for ArgoCD service accounts.
- ✅ **Git SHA Tagging** — Immutable artifact references instead of `:latest`.
- ✅ **AppProject Isolation** — Strict RBAC preventing cross-namespace resource access.
- ✅ **High Availability** — Multi-AZ NAT Gateways and PodDisruptionBudgets (`minAvailable: 2`) in production.
- ✅ **Non-Root Container Security** — Scratch-based Docker image running under `uid 1000`.
- ✅ **HPA Drift Management** — `ignoreDifferences` configured for HPA replica counters.
