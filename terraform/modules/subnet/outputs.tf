output "subnet_ids" {
  description = "Map of subnet name → self_link"
  value       = { for k, v in google_compute_subnetwork.subnet : k => v.self_link }
}

output "subnet_names" {
  description = "Map of subnet name → name"
  value       = { for k, v in google_compute_subnetwork.subnet : k => v.name }
}

output "subnet_cidrs" {
  description = "Map of subnet name → primary CIDR"
  value       = { for k, v in google_compute_subnetwork.subnet : k => v.ip_cidr_range }
}
