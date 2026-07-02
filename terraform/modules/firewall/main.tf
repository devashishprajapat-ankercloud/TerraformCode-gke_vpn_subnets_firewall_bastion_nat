# ==============================================================================
# Module: firewall
# Creates all firewall rules required for GKE cluster operation.
#
# GKE Firewall rule requirements (official Google docs):
#   https://cloud.google.com/kubernetes-engine/docs/concepts/firewall-rules
#
# Rules created:
#   1. Allow GKE control plane → nodes (webhooks, metrics, health checks)
#   2. Allow nodes → nodes (pod-to-pod within cluster)
#   3. Allow pods → pods (across secondary ranges)
#   4. Allow internal VPC traffic (node to node same subnet)
#   5. Allow health check probes from GCP load balancer IPs
#   6. Deny all ingress (default deny — all other ingress blocked)
# ==============================================================================

locals {
  # GCP Load Balancer health check source ranges — these are fixed Google IPs
  gcp_health_check_ranges = ["35.191.0.0/16", "130.211.0.0/22"]

  # GKE control plane uses this range to talk to nodes (webhooks, metrics)
  # This is the master_ipv4_cidr_block assigned to the cluster
  master_cidr = var.master_ipv4_cidr_block
}

# ==============================================================================
# Rule 1: GKE Control Plane → Nodes
# Required for: mutating/validating webhooks, metrics scraping, health probes
# GKE automatically creates a similar rule, but this explicit one ensures
# it exists before the cluster is created and is visible in Terraform state.
# ==============================================================================
resource "google_compute_firewall" "gke_master_to_nodes" {
  name        = "${var.cluster_name}-master-to-nodes"
  project     = var.project_id
  network     = var.network
  description = "Allow GKE control plane to communicate with nodes (webhooks, metrics, health)"
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = [local.master_cidr]

  # Targets all GKE nodes by network tag
  target_tags = var.node_tags

  allow {
    protocol = "tcp"
    ports    = ["443", "8443", "9443", "10250", "15017"]
    # 443    → Kubernetes API webhook admission controllers
    # 8443   → Metrics server
    # 9443   → Istio webhook (if used later)
    # 10250  → Kubelet API (control plane → kubelet)
    # 15017  → Istio pilot webhook (if used later)
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# ==============================================================================
# Rule 2: Node-to-Node Communication
# Pods on different nodes communicate via the node's primary IP.
# Required for DaemonSets, kube-proxy, kubelet communication.
# ==============================================================================
resource "google_compute_firewall" "gke_nodes_to_nodes" {
  name        = "${var.cluster_name}-nodes-to-nodes"
  project     = var.project_id
  network     = var.network
  description = "Allow inter-node communication within the GKE node subnet"
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = [var.node_subnet_cidr]
  target_tags   = var.node_tags

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# ==============================================================================
# Rule 3: Pod-to-Pod Communication
# VPC-native pods get IPs from the pod secondary range.
# This rule allows direct pod-to-pod traffic across the pod CIDR.
# ==============================================================================
resource "google_compute_firewall" "gke_pods_to_pods" {
  name        = "${var.cluster_name}-pods-to-pods"
  project     = var.project_id
  network     = var.network
  description = "Allow pod-to-pod traffic within the pod secondary IP range"
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = [var.pods_cidr]
  target_tags   = var.node_tags

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# ==============================================================================
# Rule 4: Health Check Probes from GCP Load Balancers
# When GKE services use LoadBalancer type or NEGs, GCP health checkers
# originate from these fixed IP ranges. Without this rule, health checks fail
# and backends are marked unhealthy.
# ==============================================================================
resource "google_compute_firewall" "gke_health_checks" {
  name        = "${var.cluster_name}-allow-health-checks"
  project     = var.project_id
  network     = var.network
  description = "Allow GCP load balancer health check probes to GKE nodes"
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = local.gcp_health_check_ranges
  target_tags   = var.node_tags

  allow {
    protocol = "tcp"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# ==============================================================================
# Rule 5: Nodes → Control Plane (egress)
# Nodes initiate connections to the API server for kubelet registration,
# log shipping, secret fetching, etc.
# ==============================================================================
resource "google_compute_firewall" "gke_nodes_to_master" {
  name        = "${var.cluster_name}-nodes-to-master"
  project     = var.project_id
  network     = var.network
  description = "Allow GKE nodes to reach the control plane API server"
  direction   = "EGRESS"
  priority    = 1000

  destination_ranges = [local.master_cidr]
  target_tags        = var.node_tags

  allow {
    protocol = "tcp"
    ports    = ["443", "10250"]
  }
}

# ==============================================================================
# Rule 6: Nodes → Google APIs (Private Google Access egress)
# Private Google Access allows nodes without public IPs to reach
# *.googleapis.com through Google's internal network.
# This rule is additive — Private Google Access is also enabled on the subnet.
# ==============================================================================
resource "google_compute_firewall" "gke_nodes_google_apis" {
  name        = "${var.cluster_name}-nodes-to-google-apis"
  project     = var.project_id
  network     = var.network
  description = "Allow GKE nodes to reach Google APIs via Private Google Access"
  direction   = "EGRESS"
  priority    = 1000

  # Google's restricted/private API virtual IPs
  destination_ranges = ["199.36.153.4/30", "199.36.153.8/30", "34.126.0.0/18"]
  target_tags        = var.node_tags

  allow {
    protocol = "tcp"
    ports    = ["443"]
  }
}

# ==============================================================================
# Rule 7: Nodes → Internet via Cloud NAT (egress)
# Allows nodes to pull container images from external registries and reach
# external services. Traffic exits via Cloud NAT (no public node IPs).
# ==============================================================================
resource "google_compute_firewall" "gke_nodes_internet_egress" {
  name        = "${var.cluster_name}-nodes-internet-egress"
  project     = var.project_id
  network     = var.network
  description = "Allow GKE nodes outbound internet access via Cloud NAT"
  direction   = "EGRESS"
  priority    = 1100

  destination_ranges = ["0.0.0.0/0"]
  target_tags        = var.node_tags

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
}

# ==============================================================================
# Rule 8: Deny all other ingress to GKE nodes (explicit default-deny)
# GCP has an implicit deny-all for ingress, but this rule makes it explicit
# and visible in Terraform state / audit logs.
# Lower priority (higher number) = evaluated last.
# ==============================================================================
resource "google_compute_firewall" "gke_deny_all_ingress" {
  name        = "${var.cluster_name}-deny-all-ingress"
  project     = var.project_id
  network     = var.network
  description = "Default deny all ingress to GKE nodes — explicit for audit visibility"
  direction   = "INGRESS"
  priority    = 65534

  source_ranges = ["0.0.0.0/0"]
  target_tags   = var.node_tags

  deny {
    protocol = "all"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}
