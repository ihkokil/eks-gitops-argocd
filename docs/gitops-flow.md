# GitOps Workflow & Architecture Specification

This document details the end-to-end GitOps deployment loop implemented in `eks-gitops-argocd` using AWS EKS, ArgoCD, Helm, and GitHub Actions.

---

## 1. High-Level GitOps Architecture

```mermaid
graph TD
    Dev[Developer] -->|1. Push Code / PR| GitHub[GitHub Repository]
    
    subgraph GitHub Actions CI/CD
        GitHub -->|2. Trigger CI| GHA[GitHub Actions Workflows]
        GHA -->|3. Run Unit Tests| Tests[Go Vet & Tests]
        GHA -->|4. Authenticate OIDC| AWS_OIDC[AWS IAM OIDC Role]
        GHA -->|5. Build & Push Image| ECR[Amazon ECR]
        GHA -->|6. Update values-dev.yaml| GitCommit[Commit Git SHA Tag]
    end

    subgraph Amazon EKS Cluster
        GitCommit -->|7. Poll Git Repository| ArgoCD[ArgoCD Controller]
        
        subgraph Dev Environment
            ArgoCD -->|8. Auto-Sync| DevNamespace[myapp-dev Namespace]
            DevNamespace --> DevPods[Go App Pods x2]
        end

        subgraph Prod Environment
            ArgoCD -.->|9. Manual Sync / Promotion Gate| ProdNamespace[myapp-prod Namespace]
            ProdNamespace --> ProdPods[Go App Pods x3 + PDB]
        end
    end
```

---

## 2. Step-by-Step GitOps Execution Loop

```
+-----------------------------------------------------------------------------------+
| 1. DEVELOPER WORKFLOW                                                             |
| Developer pushes feature branch -> GitHub Actions runs 'go test' & 'go vet'      |
| Developer opens PR -> 'terraform-plan.yml' verifies infra changes via OIDC        |
+-----------------------------------------------------------------------------------+
                                          |
                                          v
+-----------------------------------------------------------------------------------+
| 2. AUTOMATED BUILD & REGISTRY PUBLISH                                            |
| PR Merged to 'main' -> 'ci.yml' executes:                                         |
|  a. Builds OCI image using multi-stage Dockerfile                                |
|  b. Authenticates keylessly to AWS ECR via OIDC                                  |
|  c. Pushes image tagged with Short Git SHA ($IMAGE_TAG) and 'latest'             |
+-----------------------------------------------------------------------------------+
                                          |
                                          v
+-----------------------------------------------------------------------------------+
| 3. GITOPS HELM VALUES MUTATION                                                    |
| 'ci.yml' updates 'helm/myapp/values-dev.yaml' image.tag to $IMAGE_TAG             |
| Commits change with: "chore(ci): update dev image tag to $IMAGE_TAG [skip ci]"    |
| Pushes commit directly to main branch                                             |
+-----------------------------------------------------------------------------------+
                                          |
                                          v
+-----------------------------------------------------------------------------------+
| 4. AUTOMATED DEV CLUSTER SYNCHRONIZATION                                          |
| ArgoCD polls repository (3-min interval or Webhook trigger)                       |
| ArgoCD detects git delta in 'helm/myapp/values-dev.yaml'                          |
| ArgoCD 'dev-app' (autoSync: true, selfHeal: true) synchronizes 'myapp-dev'        |
+-----------------------------------------------------------------------------------+
                                          |
                                          v
+-----------------------------------------------------------------------------------+
| 5. PRODUCTION PROMOTION GATE                                                     |
| Dev deployment validated in staging environment                                   |
| Option A: Engineer triggers manual Sync in ArgoCD UI for 'myapp-prod'             |
| Option B: Engineer commits updated 'image.tag' in 'values-prod.yaml'              |
| ArgoCD 'prod-app' applies rollout safely adhering to PodDisruptionBudget (min 2)  |
+-----------------------------------------------------------------------------------+
```

---

## 3. Key Operational Practices

### OIDC Keyless Authentication
- Zero permanent AWS IAM credentials are stored in GitHub Secrets.
- GitHub Actions uses Web Identity Tokens (`sts:AssumeRoleWithWebIdentity`) bound to repository environment permissions.

### Automated Bot Loop Prevention
- Bot commits updating Helm values append `[skip ci]` to the commit message.
- Prevents infinite workflow recursion while ensuring full revision history auditability.

### Environment Isolation Matrix

| Operational Aspect | Development (`dev`) | Production (`prod`) |
|--------------------|---------------------|----------------------|
| **Worker Nodes**   | `t3.medium` (2 nodes, 1-3 auto) | `t3.large` (3 nodes, 2-6 auto) |
| **NAT Gateways**   | Single NAT Gateway (Cost Optimized) | 1 NAT Gateway per AZ (High Availability) |
| **ArgoCD Sync**    | Fully Automated (`autoSync: true`) | Manual Approval Required |
| **ECR Retention**  | Keep last 10 images | Keep last 30 images |
| **PDB Policy**     | Disabled | Enabled (`minAvailable: 2`) |
| **Tag Mutability** | Mutable | Immutable |
