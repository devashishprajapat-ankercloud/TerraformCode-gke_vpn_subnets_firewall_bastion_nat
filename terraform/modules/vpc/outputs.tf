output "vpc_name" {
  description = "Name of the VPC network"
  value       = google_compute_network.vpc.name
}

output "vpc_id" {
  description = "Self-link of the VPC network (used by subnets and GKE)"
  value       = google_compute_network.vpc.self_link
}

output "gateway_ipv4" {
  description = "IPv4 gateway address of the network"
  value       = google_compute_network.vpc.gateway_ipv4
}
