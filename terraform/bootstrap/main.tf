terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.27"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = var.region
}

data "aws_eks_cluster" "target" {
  name = var.cluster_name
}

data "aws_eks_cluster_auth" "target" {
  name = var.cluster_name
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.target.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.target.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.target.token
}

provider "helm" {
  kubernetes {
    host                   = data.aws_eks_cluster.target.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.target.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.target.token
  }
}

# ------------------------------------------------------------------------------
# Random Admin Password & AWS Secrets Manager Storage
# ------------------------------------------------------------------------------
resource "random_password" "argocd_admin" {
  length  = 16
  special = true
}

resource "aws_secretsmanager_secret" "argocd_admin" {
  name                    = "${var.cluster_name}-argocd-admin-password"
  description             = "Initial admin password for ArgoCD server on ${var.cluster_name}"
  recovery_window_in_days = 0

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "argocd_admin" {
  secret_id     = aws_secretsmanager_secret.argocd_admin.id
  secret_string = random_password.argocd_admin.result
}

# ------------------------------------------------------------------------------
# ArgoCD Namespace
# ------------------------------------------------------------------------------
resource "kubernetes_namespace" "argocd" {
  metadata {
    name = "argocd"
    labels = {
      "app.kubernetes.io/managed-by" = "terraform"
    }
  }
}

# ------------------------------------------------------------------------------
# ArgoCD Helm Release
# ------------------------------------------------------------------------------
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = kubernetes_namespace.argocd.metadata[0].name
  create_namespace = false

  values = [
    yamlencode({
      configs = {
        secret = {
          argocdServerAdminPassword = bcrypt(random_password.argocd_admin.result)
        }
        cm = {
          "url"                             = "https://${var.argocd_domain}"
          "application.instanceLabelKey"    = "argocd.argoproj.io/instance"
          "admin.enabled"                   = "true"
          "resource.exclusions"             = ""
        }
        rbac = {
          "policy.csv" = <<-EOT
            p, role:developer, applications, get, dev/*, allow
            p, role:developer, applications, sync, dev/*, allow
            p, role:developer, applications, get, prod/*, allow
            p, role:devops, applications, *, */*, allow
            p, role:devops, projects, *, *, allow
            g, dev-team, role:developer
            g, devops-team, role:devops
          EOT
          "policy.default" = "role:readonly"
        }
      }
      server = {
        ingress = {
          enabled          = true
          ingressClassName = "alb"
          annotations = {
            "alb.ingress.kubernetes.io/scheme"           = "internet-facing"
            "alb.ingress.kubernetes.io/target-type"      = "ip"
            "alb.ingress.kubernetes.io/backend-protocol" = "HTTPS"
            "alb.ingress.kubernetes.io/listen-ports"     = "[{\"HTTPS\":443}]"
          }
          hosts = [
            var.argocd_domain
          ]
        }
      }
    })
  ]

  depends_on = [kubernetes_namespace.argocd]
}
