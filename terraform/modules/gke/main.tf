# ==============================================================================
# Module: gke
# Creates a Private Regional GKE cluster with VPC-native networking,
# a dedicated system node pool, and a separate application node pool.
#
# Key design decisions:
#   - Private cluster: nodes have no public IPs; control plane is Google-managed
#   - VPC-native (alias IPs): pods get IPs from the secondary range, not iptables
#   - Regional: control plane and nodes are spread across asia-south1-a/b/c
#   - Workload Identity: recommended replacement for node-level service accounts
#   - Shielded nodes: protection against rootkit and bootkit attacks
# ==============================================================================

# ==============================================================================
# GKE Cluster
# ==============================================================================
resource "google_container_cluster" "cluster" {
  provider = google-beta

  name        = var.cluster_name
  project     = var.project_id
  location    = var.region         # Regional cluster — HA across zones
  description = var.description

  # The default node pool must be removed; we manage node pools explicitly below.
  remove_default_node_pool = true
  initial_node_count       = 1     # Required dummy value before removal

  network    = var.network
  subnetwork = var.subnetwork

  # --------------------------------------------------------------------------
  # VPC-Native (alias IP) networking
  # Pods and services get IPs from the secondary ranges defined on the subnet.
  # This eliminates the need for IP masquerade and simplifies network policy.
  # --------------------------------------------------------------------------
  networking_mode = "VPC_NATIVE"

  ip_allocation_policy {
    cluster_secondary_range_name  = var.pods_secondary_range_name
    services_secondary_range_name = var.services_secondary_range_name
  }

  # --------------------------------------------------------------------------
  # Private Cluster configuration
  # Nodes have private IPs only. Control plane is accessible only from
  # master_authorized_networks CIDRs.
  # --------------------------------------------------------------------------
  private_cluster_config {
    enable_private_nodes    = true            # Worker nodes have no public IPs
    enable_private_endpoint = false           # Keep public endpoint for kubectl from authorized CIDRs
    master_ipv4_cidr_block  = var.master_ipv4_cidr_block
  }

  # Allowlist of CIDRs that can reach the Kubernetes API server.
  master_authorized_networks_config {
    dynamic "cidr_blocks" {
      for_each = var.master_authorized_networks
      content {
        cidr_block   = cidr_blocks.value.cidr_block
        display_name = cidr_blocks.value.display_name
      }
    }
  }

  # --------------------------------------------------------------------------
  # Dataplane V2 (eBPF-based) — replaces kube-proxy with Cilium.
  # Required for network policy enforcement at scale.
  # --------------------------------------------------------------------------
  datapath_provider = "ADVANCED_DATAPATH"

  # --------------------------------------------------------------------------
  # Release channel — REGULAR receives stable releases ~6 weeks after launch.
  # Use STABLE for production if you want even slower rollout.
  # --------------------------------------------------------------------------
  release_channel {
    channel = var.release_channel
  }

  # --------------------------------------------------------------------------
  # Workload Identity — allows GKE service accounts to impersonate GCP IAM
  # service accounts without exporting keys. Best practice for production.
  # --------------------------------------------------------------------------
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  # --------------------------------------------------------------------------
  # Binary Authorization — requires container images to be signed.
  # Set to DISABLED initially; enable after setting up attestors.
  # --------------------------------------------------------------------------
  binary_authorization {
    evaluation_mode = "DISABLED"
  }

  # --------------------------------------------------------------------------
  # Addons
  # --------------------------------------------------------------------------
  addons_config {
    # HTTP Load Balancing addon — required if using GKE Ingress (GCE Ingress controller)
    http_load_balancing {
      disabled = false
    }

    # Horizontal Pod Autoscaling
    horizontal_pod_autoscaling {
      disabled = false
    }

    # NetworkPolicy is enforced via Dataplane V2; this addon is redundant with ADVANCED_DATAPATH
    network_policy_config {
      disabled = true
    }

    # GCS Fuse — allows mounting GCS buckets as volumes (optional)
    gcs_fuse_csi_driver_config {
      enabled = false
    }
  }

  # --------------------------------------------------------------------------
  # Network policy — enforced by Dataplane V2 (Cilium), not this toggle
  # --------------------------------------------------------------------------
  network_policy {
    enabled  = false    # Dataplane V2 handles this
    provider = "CALICO" # Ignored when Dataplane V2 is active
  }

  # --------------------------------------------------------------------------
  # Cluster autoscaling — profile-based autoscaling for node provisioning
  # --------------------------------------------------------------------------
  cluster_autoscaling {
    enabled             = false # Node auto-provisioning disabled — we define pools explicitly
    autoscaling_profile = "OPTIMIZE_UTILIZATION"
  }

  # --------------------------------------------------------------------------
  # Maintenance window — schedule maintenance during off-peak hours (UTC)
  # 22:00–06:00 UTC = 03:30–11:30 IST
  # --------------------------------------------------------------------------
  maintenance_policy {
    recurring_window {
      start_time = "2024-01-01T22:00:00Z"
      end_time   = "2024-01-02T06:00:00Z"
      recurrence = "FREQ=WEEKLY;BYDAY=SA,SU"
    }
  }

  # --------------------------------------------------------------------------
  # Logging and monitoring — required by production best practices
  # --------------------------------------------------------------------------
  logging_config {
    enable_components = ["SYSTEM_COMPONENTS", "WORKLOADS"]
  }

  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]
    managed_prometheus {
      enabled = true
    }
  }

  # --------------------------------------------------------------------------
  # Security posture — enables GKE Security Posture dashboard
  # --------------------------------------------------------------------------
  security_posture_config {
    mode               = "BASIC"
    vulnerability_mode = "VULNERABILITY_BASIC"
  }

  # Protect cluster from accidental deletion via Terraform
  deletion_protection = var.deletion_protection

  lifecycle {
    ignore_changes = [
      # Ignore changes to initial_node_count after cluster creation
      initial_node_count,
    ]
  }
}

# ==============================================================================
# System Node Pool
# Runs kube-system workloads: CoreDNS, kube-proxy, metrics-server, etc.
# Kept small and stable — no application workloads here.
# Use a taint to repel non-system pods.
# ==============================================================================
resource "google_container_node_pool" "system_pool" {
  provider = google-beta

  name     = var.system_pool_name
  project  = var.project_id
  cluster  = google_container_cluster.cluster.name
  location = var.region   # Regional — nodes spread across zones

  # Initial node count per zone. Region has 3 zones → total = initial_node_count * 3
  initial_node_count = var.system_pool_initial_node_count

  autoscaling {
    min_node_count  = var.system_pool_min_nodes
    max_node_count  = var.system_pool_max_nodes
    location_policy = "BALANCED"
  }

  management {
    auto_repair  = true   # Automatically repair unhealthy nodes
    auto_upgrade = true   # Keep nodes on same version as control plane
  }

  upgrade_settings {
    strategy        = "SURGE"
    max_surge       = 1   # One extra node spun up during upgrade
    max_unavailable = 0   # No nodes taken down before replacement is ready
  }

  node_config {
    machine_type = var.system_pool_machine_type
    disk_type    = "pd-ssd"
    disk_size_gb = 100
    image_type   = "COS_CONTAINERD"   # Container-Optimized OS — hardened, minimal

    # Dedicated service account for system pool nodes.
    # Should have minimal permissions (roles/logging.logWriter, monitoring.metricWriter).
    service_account = var.node_service_account

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    # Workload Identity on nodes
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    # Shielded instance — vTPM + integrity monitoring
    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    # Taint system pool nodes so only system pods (with toleration) schedule here
    taint {
      key    = "node-role/system"
      value  = "true"
      effect = "NO_SCHEDULE"
    }

    labels = merge(var.node_labels, {
      "node-pool" = "system"
      "env"       = var.environment
    })

    metadata = {
      disable-legacy-endpoints = "true"   # Security: disable GCE legacy metadata
    }

    tags = concat(var.node_tags, ["gke-node", "gke-system-pool"])
  }

  depends_on = [google_container_cluster.cluster]
}

# ==============================================================================
# Application Node Pool
# Runs all API and microservice workloads migrated from ECS:
#   sl-api-prod, sl-app-prod (Java/Spring Boot, backend services)
# This pool autoscales independently from the system pool.
# ==============================================================================
resource "google_container_node_pool" "app_pool" {
  provider = google-beta

  name     = var.app_pool_name
  project  = var.project_id
  cluster  = google_container_cluster.cluster.name
  location = var.region

  initial_node_count = var.app_pool_initial_node_count

  autoscaling {
    min_node_count  = var.app_pool_min_nodes
    max_node_count  = var.app_pool_max_nodes
    location_policy = "BALANCED"
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  upgrade_settings {
    strategy        = "SURGE"
    max_surge       = 2   # Allow 2 extra nodes during rolling upgrades
    max_unavailable = 0
  }

  node_config {
    machine_type = var.app_pool_machine_type
    disk_type    = "pd-ssd"
    disk_size_gb = 100
    image_type   = "COS_CONTAINERD"

    service_account = var.node_service_account

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    labels = merge(var.node_labels, {
      "node-pool" = "application"
      "env"       = var.environment
    })

    metadata = {
      disable-legacy-endpoints = "true"
    }

    tags = concat(var.node_tags, ["gke-node", "gke-app-pool"])
  }

  depends_on = [google_container_cluster.cluster]
}
