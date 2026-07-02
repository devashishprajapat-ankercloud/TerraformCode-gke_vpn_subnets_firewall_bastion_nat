output "cluster_name" {
  description = "Name of the GKE cluster"
  value       = google_container_cluster.cluster.name
}

output "cluster_id" {
  description = "Fully qualified cluster ID"
  value       = google_container_cluster.cluster.id
}

output "cluster_endpoint" {
  description = "Endpoint (IP) of the GKE cluster API server"
  value       = google_container_cluster.cluster.endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64-encoded public certificate of the cluster CA"
  value       = google_container_cluster.cluster.master_auth[0].cluster_ca_certificate
  sensitive   = true
}

output "cluster_location" {
  description = "Region of the GKE cluster"
  value       = google_container_cluster.cluster.location
}

output "system_pool_name" {
  description = "Name of the system node pool"
  value       = google_container_node_pool.system_pool.name
}

output "app_pool_name" {
  description = "Name of the application node pool"
  value       = google_container_node_pool.app_pool.name
}

output "workload_identity_pool" {
  description = "Workload Identity pool (used for binding K8s SAs to GCP SAs)"
  value       = "${var.project_id}.svc.id.goog"
}

output "get_credentials_command" {
  description = "gcloud command to configure kubectl for this cluster"
  value       = "gcloud container clusters get-credentials ${google_container_cluster.cluster.name} --region ${var.region} --project ${var.project_id}"
}
