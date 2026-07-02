# ==============================================================================
# Module: vpc
# Creates a custom-mode VPC network.
#
# Custom-mode VPCs give full CIDR control — no auto-subnets are created.
# This mirrors the STPL-PROD-VPC (10.10.0.0/16) design from AWS.
# ==============================================================================

resource "google_compute_network" "vpc" {
  name                            = var.vpc_name
  project                         = var.project_id
  description                     = var.description
  auto_create_subnetworks         = false   # Custom mode — subnets created explicitly
  routing_mode                    = var.routing_mode
  delete_default_routes_on_create = false   # Keep default internet route for Cloud NAT
  mtu                             = 1460    # GCP default; do not change for GKE
}
