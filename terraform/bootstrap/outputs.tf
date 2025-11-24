output "argocd_server_url" {
  description = "URL for the ArgoCD Web UI Ingress"
  value       = "https://${var.argocd_domain}"
}

output "argocd_initial_password_secret_arn" {
  description = "AWS Secrets Manager ARN storing the initial ArgoCD admin password"
  value       = aws_secretsmanager_secret.argocd_admin.arn
}
