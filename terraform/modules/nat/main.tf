# ==============================================================================
# Module: nat
# Creates Cloud Router + Cloud NAT for private node outbound internet access.
#
# Provides outbound internet access for private GKE nodes (no public IPs on nodes).
# Cloud Router is required as the control plane for NAT and future BGP/VPN.
# Cloud NAT allows private GKE nodes to pull container images and reach
# external APIs without a public IP on the node.
# ==============================================================================

# Cloud Router — regional BGP router. Required by Cloud NAT.
resource "google_compute_router" "router" {
  name        = var.router_name
  project     = var.project_id
  region      = var.region
  network     = var.vpc_id
  description = "Cloud Router for ${var.region} — supports Cloud NAT and optional future BGP"

  bgp {
    asn = var.router_asn
  }
}

# Cloud NAT — provides outbound internet for private nodes (no public IPs on nodes).
resource "google_compute_router_nat" "nat" {
  name                               = var.nat_name
  project                            = var.project_id
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = var.nat_ip_allocate_option
  source_subnetwork_ip_ranges_to_nat = var.source_subnetwork_ip_ranges_to_nat

  # NAT only the specific GKE node subnet — not the entire VPC.
  # This is more secure than ALL_SUBNETWORKS_ALL_IP_RANGES.
  dynamic "subnetwork" {
    for_each = var.source_subnetwork_ip_ranges_to_nat == "LIST_OF_SUBNETWORKS" ? var.nat_subnetworks : []
    content {
      name                    = subnetwork.value.name
      source_ip_ranges_to_nat = subnetwork.value.source_ip_ranges_to_nat
    }
  }

  # Log only errors by default to avoid excessive log volume.
  # Set to ALL to debug connectivity issues.
  log_config {
    enable = true
    filter = var.nat_log_filter
  }

  # Minimum ports per VM — 64 is GCP default; raise if seeing port exhaustion.
  min_ports_per_vm = var.min_ports_per_vm

  # Enable Dynamic Port Allocation to handle burst traffic.
  enable_dynamic_port_allocation = var.enable_dynamic_port_allocation
}
