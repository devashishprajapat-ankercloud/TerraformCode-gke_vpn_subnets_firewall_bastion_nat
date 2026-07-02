output "master_to_nodes_rule" {
  description = "Name of the master-to-nodes firewall rule"
  value       = google_compute_firewall.gke_master_to_nodes.name
}

output "nodes_to_nodes_rule" {
  description = "Name of the node-to-node firewall rule"
  value       = google_compute_firewall.gke_nodes_to_nodes.name
}

output "pods_to_pods_rule" {
  description = "Name of the pod-to-pod firewall rule"
  value       = google_compute_firewall.gke_pods_to_pods.name
}

output "health_checks_rule" {
  description = "Name of the health-check firewall rule"
  value       = google_compute_firewall.gke_health_checks.name
}

output "deny_all_ingress_rule" {
  description = "Name of the default-deny ingress firewall rule"
  value       = google_compute_firewall.gke_deny_all_ingress.name
}
