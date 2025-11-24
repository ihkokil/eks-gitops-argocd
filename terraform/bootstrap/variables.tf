variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS Cluster Name"
  type        = string
  default     = "myapp-dev-eks"
}

variable "argocd_chart_version" {
  description = "Helm chart version for ArgoCD"
  type        = string
  default     = "6.7.18"
}

variable "argocd_domain" {
  description = "Domain name for ArgoCD Ingress"
  type        = string
  default     = "argocd.example.com"
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default = {
    Project   = "myapp"
    ManagedBy = "Terraform"
  }
}
