provider "aws" {
  region = var.region
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  cluster_name = "myapp-${var.environment}-eks"
  azs          = slice(data.aws_availability_zones.available.names, 0, 3)

  tags = {
    Environment = var.environment
    Project     = "myapp"
    ManagedBy   = "Terraform"
  }
}

module "vpc" {
  source = "../../modules/vpc"

  environment          = var.environment
  region               = var.region
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = local.azs
  single_nat_gateway   = false # HA: 1 NAT Gateway per AZ in prod
  cluster_name         = local.cluster_name
  tags                 = local.tags
}

module "eks" {
  source = "../../modules/eks"

  environment        = var.environment
  region             = var.region
  cluster_name       = local.cluster_name
  cluster_version    = var.cluster_version
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  node_instance_type = var.node_instance_type
  node_desired_size  = var.node_desired_size
  node_min_size      = var.node_min_size
  node_max_size      = var.node_max_size
  tags               = local.tags
}

module "ecr" {
  source = "../../modules/ecr"

  environment            = var.environment
  repository_name        = var.repository_name
  image_tag_mutability   = "IMMUTABLE" # Production tags are immutable
  scan_on_push           = true
  lifecycle_policy_count = var.lifecycle_policy_count
  tags                   = local.tags
}
