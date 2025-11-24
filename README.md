# Production-Grade EKS GitOps with ArgoCD

[![CI/CD Pipeline](https://github.com/ihkokil/eks-gitops-argocd/actions/workflows/ci.yml/badge.svg)](https://github.com/ihkokil/eks-gitops-argocd/actions/workflows/ci.yml)
[![Terraform Plan](https://github.com/ihkokil/eks-gitops-argocd/actions/workflows/terraform-plan.yml/badge.svg)](https://github.com/ihkokil/eks-gitops-argocd/actions/workflows/terraform-plan.yml)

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
│   │   ├── main.go            # Go HTTP Server with /, /health, and /ready endpoints
│   │   ├── go.mod             # Go 1.22 module file
│   │   └── go.sum             # Go module checksums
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

To link your AWS environment for automated deployments with zero persistent credentials stored in GitHub:

```bash
# 1. Set GitHub Secrets (Keyless OIDC for Production Deployment)
gh secret set AWS_ROLE_ARN -b "arn:aws:iam::123456789012:role/github-actions-role"
gh secret set AWS_REGION -b "us-east-1"
gh secret set ECR_REGISTRY -b "123456789012.dkr.ecr.us-east-1.amazonaws.com"

# 2. Create GitHub Environments for Prod Approval Gates
gh api repos/ihkokil/eks-gitops-argocd/environments/dev --method PUT
gh api repos/ihkokil/eks-gitops-argocd/environments/prod \
  --method PUT \
  -f "reviewers[][type]=User" \
  -f "reviewers[][id]=YOUR_USER_ID"
```

> **Note:** If repository secrets are omitted (e.g. in showcase mode), the workflows automatically run all Go tests, code formatting checks, and Terraform validations cleanly without failing.

---

## 🔒 Production Readiness & Best Practices

- ✅ **Keyless OIDC Auth** — Zero hardcoded AWS secrets in GitHub Actions.
- ✅ **IRSA Integration** — Fine-grained IAM roles for ArgoCD service accounts.
- ✅ **Git SHA Tagging** — Immutable artifact references instead of `:latest`.
- ✅ **AppProject Isolation** — Strict RBAC preventing cross-namespace resource access.
- ✅ **High Availability** — Multi-AZ NAT Gateways and PodDisruptionBudgets (`minAvailable: 2`) in production.
- ✅ **Non-Root Container Security** — Scratch-based Docker image running under `uid 1000`.
- ✅ **HPA Drift Management** — `ignoreDifferences` configured for HPA replica counters.

---

## 👤 Author & Contact

**Md. Iqbal Haider Khan**
- Email: [ihkokil@gmail.com](mailto:ihkokil@gmail.com)
- LinkedIn: [https://www.linkedin.com/in/ihkokil/](https://www.linkedin.com/in/ihkokil/)
- GitHub: [https://www.github.com/ihkokil/](https://www.github.com/ihkokil/)

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

