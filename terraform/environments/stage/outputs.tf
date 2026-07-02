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
