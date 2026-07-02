# ==============================================================================
# Module: subnet
# Creates regional subnets with optional secondary IP ranges.
#
# GCP subnets are regional (not zonal), unlike AWS where each subnet is tied
# to a single AZ. A regional GKE cluster spans all zones within this subnet.
#
# Secondary ranges:
#   - pods_range_name    → used by GKE for pod IP allocation (VPC-native)
#   - services_range_name → used by GKE for ClusterIP service allocation
# ==============================================================================

resource "google_compute_subnetwork" "subnet" {
  for_each = { for s in var.subnets : s.name => s }

  name                     = each.value.name
  project                  = var.project_id
  region                   = each.value.region
  network                  = var.vpc_id
  ip_cidr_range            = each.value.cidr
  description              = lookup(each.value, "description", "")
  private_ip_google_access = each.value.private_google_access

  # Secondary ranges are attached only to GKE node subnets.
  # Each alias IP block on a pod is drawn from the pods secondary range.
  dynamic "secondary_ip_range" {
    for_each = lookup(each.value, "secondary_ranges", [])
    content {
      range_name    = secondary_ip_range.value.range_name
      ip_cidr_range = secondary_ip_range.value.cidr
    }
  }

  # Cloud Logging captures subnet flow logs — useful for network troubleshooting.
  dynamic "log_config" {
    for_each = lookup(each.value, "enable_flow_logs", false) ? [1] : []
    content {
      aggregation_interval = "INTERVAL_5_SEC"
      flow_sampling        = 0.5
      metadata             = "INCLUDE_ALL_METADATA"
    }
  }
}
