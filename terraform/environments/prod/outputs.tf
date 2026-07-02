# ==============================================================================
# outputs.tf
# Exposes key resource identifiers after apply.
# Use these in CI/CD pipelines or to configure kubectl.
# ==============================================================================

output "vpc_name" {
  description = "Name of the VPC network"
  value       = module.vpc.vpc_name
}

output "vpc_id" {
  description = "Self-link of the VPC network"
  value       = module.vpc.vpc_id
}

output "gke_node_subnet_id" {
  description = "Self-link of the GKE node subnet"
  value       = module.subnets.subnet_ids[var.gke_node_subnet_name]
}

output "subnet_cidrs" {
  description = "Map of subnet names to their primary CIDRs"
  value       = module.subnets.subnet_cidrs
}

output "cloud_router_name" {
  description = "Name of the Cloud Router"
  value       = module.nat.router_name
}

output "cloud_nat_name" {
  description = "Name of the Cloud NAT"
  value       = module.nat.nat_name
}

output "gke_cluster_name" {
  description = "Name of the GKE cluster"
  value       = module.gke.cluster_name
}

output "gke_cluster_location" {
  description = "Region of the GKE cluster"
  value       = module.gke.cluster_location
}

output "gke_cluster_endpoint" {
  description = "GKE API server endpoint (private)"
  value       = module.gke.cluster_endpoint
  sensitive   = true
}

output "gke_cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate"
  value       = module.gke.cluster_ca_certificate
  sensitive   = true
}

output "gke_system_pool_name" {
  description = "Name of the system node pool"
  value       = module.gke.system_pool_name
}

output "gke_app_pool_name" {
  description = "Name of the application node pool"
  value       = module.gke.app_pool_name
}

output "workload_identity_pool" {
  description = "Workload Identity pool for binding K8s service accounts to GCP IAM"
  value       = module.gke.workload_identity_pool
}

output "kubectl_config_command" {
  description = "Run this command to configure kubectl after apply"
  value       = module.gke.get_credentials_command
}
