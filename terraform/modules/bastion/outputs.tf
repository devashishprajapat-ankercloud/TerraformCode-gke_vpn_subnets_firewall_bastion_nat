# ==============================================================================
# Module: bastion — outputs
# ==============================================================================

output "bastion_name" {
  description = "Name of the bastion VM"
  value       = google_compute_instance.bastion.name
}

output "bastion_zone" {
  description = "Zone the bastion is deployed in"
  value       = google_compute_instance.bastion.zone
}

output "bastion_internal_ip" {
  description = "Internal VPC IP of the bastion (inside the dedicated bastion subnet)"
  value       = google_compute_instance.bastion.network_interface[0].network_ip
}

output "bastion_subnet_cidr" {
  description = "CIDR of the dedicated bastion subnet — add this to master_authorized_networks"
  value       = google_compute_subnetwork.bastion.ip_cidr_range
}

output "bastion_subnet_self_link" {
  description = "Self-link of the bastion subnet (for reference)"
  value       = google_compute_subnetwork.bastion.self_link
}

output "bastion_sa_email" {
  description = "Email of the bastion service account"
  value       = google_service_account.bastion.email
}

output "ssh_command" {
  description = <<-EOT
    Run this on your laptop to open an IAP SSH tunnel to the bastion.
    No public IP is needed. IAP authenticates you via your GCP identity.
  EOT
  value       = "gcloud compute ssh ${google_compute_instance.bastion.name} --zone=${google_compute_instance.bastion.zone} --project=${var.project_id} --tunnel-through-iap"
}

output "startup_log_command" {
  description = "Check whether the startup script (gcloud/kubectl/terraform install) completed"
  value       = "gcloud compute ssh ${google_compute_instance.bastion.name} --zone=${google_compute_instance.bastion.zone} --project=${var.project_id} --tunnel-through-iap --command='sudo tail -50 /var/log/bastion-startup.log'"
}

output "kubectl_verify_command" {
  description = "Verify kubectl is working and can reach the GKE cluster via the bastion"
  value       = "gcloud compute ssh ${google_compute_instance.bastion.name} --zone=${google_compute_instance.bastion.zone} --project=${var.project_id} --tunnel-through-iap --command='kubectl get nodes'"
}
