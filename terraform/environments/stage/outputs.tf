output "vpc_name" {
  value = module.vpc.vpc_name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "gke_node_subnet_id" {
  value = module.subnets.subnet_ids[var.gke_node_subnet_name]
}

output "subnet_cidrs" {
  value = module.subnets.subnet_cidrs
}

output "cloud_router_name" {
  value = module.nat.router_name
}

output "cloud_nat_name" {
  value = module.nat.nat_name
}

output "gke_cluster_name" {
  value = module.gke.cluster_name
}

output "gke_cluster_location" {
  value = module.gke.cluster_location
}

output "gke_cluster_endpoint" {
  value     = module.gke.cluster_endpoint
  sensitive = true
}

output "gke_cluster_ca_certificate" {
  value     = module.gke.cluster_ca_certificate
  sensitive = true
}

output "gke_system_pool_name" {
  value = module.gke.system_pool_name
}

output "gke_app_pool_name" {
  value = module.gke.app_pool_name
}

output "workload_identity_pool" {
  value = module.gke.workload_identity_pool
}

output "kubectl_config_command" {
  value = module.gke.get_credentials_command
}

# ==============================================================================
# Bastion outputs
# ==============================================================================

output "bastion_name" {
  description = "Bastion VM name"
  value       = module.bastion.bastion_name
}

output "bastion_internal_ip" {
  description = "Bastion internal IP (inside dedicated bastion subnet 10.200.32.0/28)"
  value       = module.bastion.bastion_internal_ip
}

output "bastion_subnet_cidr" {
  description = "Bastion dedicated subnet CIDR — this is in master_authorized_networks"
  value       = module.bastion.bastion_subnet_cidr
}

output "bastion_sa_email" {
  description = "Bastion service account email"
  value       = module.bastion.bastion_sa_email
}

output "ssh_command" {
  description = "SSH into the bastion via IAP — run this on your laptop"
  value       = module.bastion.ssh_command
}

output "startup_log_command" {
  description = "Verify startup script (gcloud/kubectl/terraform install) completed"
  value       = module.bastion.startup_log_command
}

output "kubectl_verify_command" {
  description = "Verify kubectl works from the bastion against the GKE cluster"
  value       = module.bastion.kubectl_verify_command
}
