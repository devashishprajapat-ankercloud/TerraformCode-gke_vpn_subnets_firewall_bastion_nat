# ==============================================================================
# variables.tf — Production environment
# All values are injected via terraform.tfvars or CI/CD pipeline variables.
# No defaults for security-critical values (project_id, etc.)
# ==============================================================================

# ------------------------------------------------------------------------------
# Project & Region
# ------------------------------------------------------------------------------
variable "project_id" {
  description = "GCP Project ID. Set in terraform.tfvars — never hardcode."
  type        = string
}

variable "region" {
  description = "GCP region for all resources"
  type        = string
  default     = "asia-south1"
}

variable "environment" {
  description = "Environment label applied to all resources"
  type        = string
  default     = "prod"
}

# ------------------------------------------------------------------------------
# VPC
# ------------------------------------------------------------------------------
variable "vpc_name" {
  description = "Name of the VPC network"
  type        = string
  default     = "ximkart-prod-vpc"
}

# ------------------------------------------------------------------------------
# Subnets
# ------------------------------------------------------------------------------
variable "gke_node_subnet_name" {
  description = "Name of the GKE node subnet"
  type        = string
  default     = "ximkart-prod-gke-nodes"
}

variable "gke_node_subnet_cidr" {
  description = "Primary CIDR for GKE node subnet (maps to AWS private app subnet)"
  type        = string
  default     = "10.100.28.0/22"
}

variable "future_subnet_name" {
  description = "Name of the reserved future-use subnet"
  type        = string
  default     = "ximkart-prod-reserved"
}

variable "future_subnet_cidr" {
  description = "CIDR for reserved future-use subnet"
  type        = string
  default     = "10.100.40.0/24"
}

variable "pods_secondary_range_name" {
  description = "Name of the secondary range for GKE pods"
  type        = string
  default     = "gke-pods"
}

variable "pods_cidr" {
  description = "CIDR for the GKE pod secondary range"
  type        = string
  default     = "10.101.0.0/16"
}

variable "services_secondary_range_name" {
  description = "Name of the secondary range for GKE services"
  type        = string
  default     = "gke-services"
}

variable "services_cidr" {
  description = "CIDR for the GKE service secondary range"
  type        = string
  default     = "10.102.0.0/20"
}

# ------------------------------------------------------------------------------
# Cloud NAT
# ------------------------------------------------------------------------------
variable "router_name" {
  description = "Name of the Cloud Router"
  type        = string
  default     = "ximkart-prod-router"
}

variable "nat_name" {
  description = "Name of the Cloud NAT"
  type        = string
  default     = "ximkart-prod-nat"
}

# ------------------------------------------------------------------------------
# GKE Cluster
# ------------------------------------------------------------------------------
variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
  default     = "ximkart-prod-gke"
}

variable "master_ipv4_cidr_block" {
  description = "Control plane CIDR block. Must be /28, no overlap with VPC/pods/services."
  type        = string
  default     = "172.16.0.0/28"
}

variable "master_authorized_networks" {
  description = "CIDRs allowed to reach the GKE API server"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = [
    {
      cidr_block   = "10.100.0.0/16"
      display_name = "prod-vpc"
    }
  ]
}

variable "release_channel" {
  description = "GKE release channel: REGULAR for production"
  type        = string
  default     = "REGULAR"
}

variable "deletion_protection" {
  description = "Prevent accidental cluster deletion via Terraform"
  type        = bool
  default     = true
}

variable "node_service_account" {
  description = "Email of the GCP service account for GKE nodes"
  type        = string
}

# ------------------------------------------------------------------------------
# Node Pools
# ------------------------------------------------------------------------------
variable "system_pool_machine_type" {
  description = "Machine type for system pool"
  type        = string
  default     = "e2-standard-2"
}

variable "system_pool_min_nodes" {
  description = "Min nodes per zone in system pool"
  type        = number
  default     = 1
}

variable "system_pool_max_nodes" {
  description = "Max nodes per zone in system pool"
  type        = number
  default     = 3
}

variable "app_pool_machine_type" {
  description = "Machine type for application pool (e2-standard-4 ≈ 4 vCPU, 16GB)"
  type        = string
  default     = "e2-standard-4"
}

variable "app_pool_min_nodes" {
  description = "Min nodes per zone in application pool"
  type        = number
  default     = 2
}

variable "app_pool_max_nodes" {
  description = "Max nodes per zone in application pool"
  type        = number
  default     = 10
}

variable "node_tags" {
  description = "Network tags applied to all GKE nodes — used by firewall rules"
  type        = list(string)
  default     = ["ximkart-prod-gke-node"]
}

variable "node_labels" {
  description = "Labels applied to all GKE nodes"
  type        = map(string)
  default = {
    "managed-by" = "terraform"
    "cluster"    = "ximkart-prod-gke"
  }
}
