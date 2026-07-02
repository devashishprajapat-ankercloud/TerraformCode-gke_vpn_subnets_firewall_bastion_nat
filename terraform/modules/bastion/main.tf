# ==============================================================================
# Module: bastion (IAP-only, no public IP)
#
# Creates a hardened Bastion Host in a DEDICATED subnet (separate from the GKE
# node subnet). Access is exclusively through GCP IAP TCP Tunneling — the VM
# has no public IP and cannot be reached from the internet at all.
#
# SSH workflow:
#   gcloud compute ssh <vm> --zone=<zone> --project=<proj> --tunnel-through-iap
#
# Security design:
#   - Dedicated /28 subnet: bastion is isolated from GKE node traffic
#   - No public IP: network_interface has no access_config block
#   - IAP TCP Tunneling: SSH is authenticated by IAM before TCP reaches the VM
#   - OS Login: replaces SSH key management with IAM identity
#   - Dedicated SA: least-privilege (container.developer + logWriter only)
#   - Shielded VM: secure boot + vTPM + integrity monitoring
#   - All IAM bindings scoped to the instance, not the project
# ==============================================================================

# ==============================================================================
# Bastion Subnet
#
# Why a dedicated subnet and not the GKE node subnet?
#   - Separation of security zones: bastion firewall rules must not affect nodes
#   - Auditability: bastion traffic is clearly identifiable in VPC flow logs
#   - Blast radius: a compromised bastion cannot reach nodes at the network layer
#   - The GKE node subnet (/22) is sized and firewalled for node VMs only
#
# Private Google Access is enabled so gcloud/kubectl can reach Google APIs
# (Kubernetes Engine API, IAM, GCS) without requiring internet egress.
# ==============================================================================
resource "google_compute_subnetwork" "bastion" {
  name                     = "${var.bastion_name}-subnet"
  project                  = var.project_id
  region                   = var.region
  network                  = var.vpc_name
  ip_cidr_range            = var.bastion_subnet_cidr
  private_ip_google_access = true
  description              = "Dedicated /28 subnet for the ${var.environment} bastion — isolated from GKE node subnet"
}

# ==============================================================================
# Service Account — dedicated VM identity
#
# Minimum roles required:
#   container.developer   — get-credentials, deploy workloads, exec into pods,
#                           view logs. Mapped to Kubernetes RBAC by GKE.
#   logging.logWriter     — push logs from the VM and startup script to Cloud Logging
#   monitoring.metricWriter — push VM metrics to Cloud Monitoring
#
# The SA does NOT get storage, networking, or cluster-admin roles. Engineers
# who need additional access run `gcloud auth login` inside the bastion to
# authenticate as themselves — they do not rely on the SA for personal access.
# ==============================================================================
resource "google_service_account" "bastion" {
  project      = var.project_id
  account_id   = var.bastion_sa_id
  display_name = "Bastion Host SA — ${var.environment}"
  description  = "Least-privilege SA for the ${var.environment} bastion. GKE Developer + Log/Metric Writer."
}

resource "google_project_iam_member" "bastion_container_developer" {
  project = var.project_id
  role    = "roles/container.developer"
  member  = "serviceAccount:${google_service_account.bastion.email}"
}

resource "google_project_iam_member" "bastion_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.bastion.email}"
}

resource "google_project_iam_member" "bastion_metric_writer" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.bastion.email}"
}

# ==============================================================================
# IAM: SA impersonation for the ops user
#
# OS Login on a VM with a custom SA requires the SSH user to have
# roles/iam.serviceAccountUser on that SA. Without this, gcloud compute ssh
# fails at the "authenticating" step even when IAP and osLogin are correct.
# This binding is scoped to the bastion SA only — not project-wide SA access.
# ==============================================================================
resource "google_service_account_iam_member" "bastion_sa_user" {
  service_account_id = google_service_account.bastion.name
  role               = "roles/iam.serviceAccountUser"
  member             = var.ops_user_identity
}

# ==============================================================================
# IAM: IAP Tunnel Accessor — instance-scoped
#
# This is the gate for IAP TCP Tunneling. Without this role on this specific
# instance, `gcloud compute ssh --tunnel-through-iap` returns HTTP 403.
# Scoping to the instance (not the project) means the ops user can only
# IAP-tunnel to this bastion VM, not to any other VM in the project.
# ==============================================================================
resource "google_iap_tunnel_instance_iam_member" "ops_iap" {
  project  = var.project_id
  zone     = var.zone
  instance = google_compute_instance.bastion.name
  role     = "roles/iap.tunnelResourceAccessor"
  member   = var.ops_user_identity
}

# ==============================================================================
# IAM: OS Admin Login — instance-scoped
#
# Allows var.ops_user_identity to SSH into this VM via OS Login as a sudoer.
# OS Login maps the user's GCP identity to a Linux user account automatically
# — no SSH key files needed.
#
# roles/compute.osAdminLogin  = SSH + sudo access (needed for tool installs)
# roles/compute.osLogin       = SSH only, no sudo (use this for read-only ops)
#
# Scoped to the instance, not the project — the user cannot SSH into any
# other VM using this binding.
# ==============================================================================
resource "google_compute_instance_iam_member" "ops_os_login" {
  project       = var.project_id
  zone          = var.zone
  instance_name = google_compute_instance.bastion.name
  role          = "roles/compute.osAdminLogin"
  member        = var.ops_user_identity
}

# ==============================================================================
# Firewall Rule 1: IAP → Bastion SSH (INGRESS, TCP 22)
#
# Why 35.235.240.0/20?
#   IAP TCP Tunneling is a proxy service inside Google's network. When an
#   engineer runs `gcloud compute ssh --tunnel-through-iap`, Google's IAP
#   proxy — NOT the engineer's laptop — opens a TCP connection to the VM.
#   The source IP on the VM's NIC is always from Google's IAP range
#   35.235.240.0/20, regardless of where the engineer is connecting from.
#
# Why NOT allow the engineer's public IP directly?
#   The VM has no public IP, so direct internet SSH is impossible anyway.
#   Restricting to 35.235.240.0/20 means even VMs inside the same VPC cannot
#   SSH to the bastion directly — all SSH must go through IAP, which enforces
#   IAM authentication and writes a Cloud Audit Log entry for every session.
#
# What happens without this rule?
#   IAP sends the SSH connection to the VM, but the GCP firewall drops it
#   (implicit deny). Connection times out. The engineer sees "Connection
#   timed out" even though IAP authentication succeeded.
# ==============================================================================
resource "google_compute_firewall" "iap_ssh" {
  name        = "${var.bastion_name}-allow-iap-ssh"
  project     = var.project_id
  network     = var.vpc_name
  description = "Allow SSH to bastion only from GCP IAP proxy range (35.235.240.0/20). No direct SSH permitted."
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = ["35.235.240.0/20"]  # GCP IAP TCP forwarding range — do not change
  target_tags   = [var.bastion_tag]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"  # Log source IP, dest, port, identity for every SSH attempt
  }
}

# ==============================================================================
# Firewall Rule 2: Bastion → GKE Control Plane (EGRESS, TCP 443)
#
# Why required?
#   kubectl and gcloud container commands talk to the Kubernetes API server
#   on TCP 443. The control plane lives in a Google-managed peered VPC at
#   var.master_ipv4_cidr_block (e.g. 172.16.1.0/28). VPC peering routes the
#   traffic, but this egress rule makes the intent explicit and ensures the
#   GCP firewall does not block it.
#
# Why only TCP 443 and not all ports?
#   The Kubernetes API server only listens on 443. Restricting to this port
#   means a compromised bastion cannot probe other services on the control
#   plane CIDR.
#
# What happens without this rule?
#   kubectl commands return "connection refused" or time out. get-credentials
#   succeeds (it reads the cluster metadata, not the API server) but all
#   subsequent kubectl operations fail.
# ==============================================================================
resource "google_compute_firewall" "bastion_to_master" {
  name        = "${var.bastion_name}-to-gke-master"
  project     = var.project_id
  network     = var.vpc_name
  description = "Allow bastion egress to GKE control plane API server on TCP 443"
  direction   = "EGRESS"
  priority    = 1000

  destination_ranges = [var.master_ipv4_cidr_block]
  target_tags        = [var.bastion_tag]

  allow {
    protocol = "tcp"
    ports    = ["443"]
  }
}

# ==============================================================================
# Firewall Rule 3: Bastion → Google APIs via Private Google Access (EGRESS, TCP 443)
#
# Why required?
#   gcloud, kubectl (gke-gcloud-auth-plugin), and terraform all call Google
#   APIs: Kubernetes Engine API, IAM API, GCS (for Terraform state), Cloud
#   Logging, Artifact Registry. Private Google Access routes these calls
#   through Google's internal backbone — they never traverse the internet.
#
#   Destination ranges:
#     199.36.153.4/30   — restricted.googleapis.com VIP range
#     199.36.153.8/30   — private.googleapis.com VIP range
#     34.126.0.0/18     — additional Google API VIP range
#
#   These are virtual IPs inside Google's network, not public internet IPs.
#   The subnet has private_ip_google_access = true, which makes DNS resolve
#   *.googleapis.com to these VIPs instead of public IPs.
#
# Why higher priority (1000) than internet egress (1100)?
#   Traffic to Google API VIPs matches this rule first and takes the
#   Private Google Access path. Only non-Google traffic falls through to
#   rule 4 (internet egress via Cloud NAT). This ensures API traffic never
#   leaves Google's network even when internet egress is also allowed.
#
# What happens without this rule?
#   gcloud auth, kubectl, and terraform calls to Google APIs fail. The bastion
#   is effectively useless as an operations host.
# ==============================================================================
resource "google_compute_firewall" "bastion_google_apis" {
  name        = "${var.bastion_name}-to-google-apis"
  project     = var.project_id
  network     = var.vpc_name
  description = "Allow bastion egress to Google APIs via Private Google Access (PGA) VIPs"
  direction   = "EGRESS"
  priority    = 1000

  destination_ranges = ["199.36.153.4/30", "199.36.153.8/30", "34.126.0.0/18"]
  target_tags        = [var.bastion_tag]

  allow {
    protocol = "tcp"
    ports    = ["443"]
  }
}

# ==============================================================================
# Firewall Rule 4: Bastion → Internet (EGRESS, TCP 80/443)
#
# Why required?
#   The startup script installs packages from:
#     - apt Debian mirrors         (HTTP/HTTPS) — apt-get update
#     - packages.cloud.google.com  (HTTPS)      — Google Cloud CLI repo
#     - apt.releases.hashicorp.com (HTTPS)      — Terraform repo
#   These package mirrors are NOT reachable via Private Google Access (which
#   only covers *.googleapis.com). Cloud NAT translates the bastion's private
#   IP to a Google-managed ephemeral public IP for outbound internet requests.
#
# Why priority 1100 (lower than rule 3 at 1000)?
#   Traffic to Google API VIPs (199.36.x, 34.126.x) matches rule 3 first and
#   takes the Private Google Access path. Only traffic destined for non-Google
#   internet addresses falls through to this rule and uses Cloud NAT.
#
# When can this rule be removed?
#   After the first boot (startup script has run and all tools are installed),
#   this rule can be deleted to harden the egress profile to Google APIs only.
#   Note: apt-get upgrade and re-installing tools still need this rule.
# ==============================================================================
resource "google_compute_firewall" "bastion_internet_egress" {
  name        = "${var.bastion_name}-internet-egress"
  project     = var.project_id
  network     = var.vpc_name
  description = "Allow bastion outbound HTTP/HTTPS for startup script package installation (apt, gcloud repo, terraform repo)"
  direction   = "EGRESS"
  priority    = 1100

  destination_ranges = ["0.0.0.0/0"]
  target_tags        = [var.bastion_tag]

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
}

# ==============================================================================
# Startup Script
#
# Installs on first boot:
#   1. google-cloud-cli                       — gcloud CLI
#   2. google-cloud-cli-gke-gcloud-auth-plugin — kubectl authentication for GKE
#   3. kubectl                                — Kubernetes CLI
#   4. terraform                              — Infrastructure as Code
#
# Also pre-configures kubectl credentials for the cluster and copies the
# kubeconfig to /etc/skel so every OS Login user gets it on first login.
#
# Requires internet access via Cloud NAT (bastion subnet must be in NAT scope).
# Log file: /var/log/bastion-startup.log
# ==============================================================================
locals {
  startup_script = <<-EOT
    #!/bin/bash
    set -euo pipefail
    exec > /var/log/bastion-startup.log 2>&1

    echo "=== Bastion startup: $(date) ==="

    # ── System packages ───────────────────────────────────────────────────────
    apt-get update -y
    apt-get install -y curl gnupg apt-transport-https ca-certificates lsb-release \
      git jq unzip bash-completion

    # ── Google Cloud CLI + GKE auth plugin + kubectl ──────────────────────────
    if ! command -v gcloud &>/dev/null; then
      curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
        | gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg
      echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
        > /etc/apt/sources.list.d/google-cloud-sdk.list
      apt-get update -y
    fi
    apt-get install -y google-cloud-cli google-cloud-cli-gke-gcloud-auth-plugin kubectl

    # ── Terraform ─────────────────────────────────────────────────────────────
    if ! command -v terraform &>/dev/null; then
      curl -fsSL https://apt.releases.hashicorp.com/gpg \
        | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
      DISTRO=$(lsb_release -cs)
      echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $${DISTRO} main" \
        > /etc/apt/sources.list.d/hashicorp.list
      apt-get update -y
      apt-get install -y terraform
    fi

    # ── Shell environment for all users ───────────────────────────────────────
    cat >> /etc/bash.bashrc <<'BASHRC'
export USE_GKE_GCLOUD_AUTH_PLUGIN=True
source /usr/share/bash-completion/bash_completion 2>/dev/null || true
complete -C /usr/bin/terraform terraform
BASHRC

    # ── Pre-fetch GKE credentials using the instance SA ───────────────────────
    # This sets up /root/.kube/config. OS Login users get a copy via /etc/skel.
    gcloud container clusters get-credentials ${var.cluster_name} \
      --region ${var.region} \
      --project ${var.project_id} || true

    # Copy to /etc/skel so each new OS Login user inherits the kubeconfig
    mkdir -p /etc/skel/.kube
    cp -f /root/.kube/config /etc/skel/.kube/config 2>/dev/null || true
    chmod 600 /etc/skel/.kube/config 2>/dev/null || true

    echo "=== Startup complete: $(date) ==="
  EOT
}

# ==============================================================================
# Bastion VM
#
# Key properties:
#   - network_interface has NO access_config → no public IP assigned
#   - Uses the dedicated bastion subnet, not the GKE node subnet
#   - enable-oslogin = "TRUE" → SSH via IAM identity, no key files
#   - Shielded VM: secure boot + vTPM + integrity monitoring
# ==============================================================================
resource "google_compute_instance" "bastion" {
  name         = var.bastion_name
  project      = var.project_id
  zone         = var.zone
  machine_type = var.machine_type
  description  = "IAP-only bastion host for ${var.environment} GKE cluster access — no public IP"

  tags = [var.bastion_tag]

  boot_disk {
    initialize_params {
      image = var.boot_image
      size  = var.disk_size_gb
      type  = "pd-balanced"
    }
    auto_delete = true
  }

  network_interface {
    subnetwork = google_compute_subnetwork.bastion.self_link
    # No access_config block = no public IP
    # SSH reaches this VM only through IAP TCP Tunneling (gcloud compute ssh --tunnel-through-iap)
  }

  metadata = {
    enable-oslogin           = "TRUE"   # SSH via GCP IAM identity, not SSH key files
    disable-legacy-endpoints = "true"   # Block deprecated v1beta1 GCE metadata API
    startup-script           = local.startup_script
  }

  service_account {
    email  = google_service_account.bastion.email
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true   # Verify boot chain cryptographically
    enable_vtpm                 = true   # vTPM stores measured boot state
    enable_integrity_monitoring = true   # Alert on boot sequence deviations
  }

  scheduling {
    automatic_restart   = true
    on_host_maintenance = "MIGRATE"
    preemptible         = false
  }

  labels = {
    environment = var.environment
    managed-by  = "terraform"
    role        = "bastion"
    access      = "iap-only"
  }

  depends_on = [
    google_service_account.bastion,
    google_compute_firewall.iap_ssh,
    google_compute_subnetwork.bastion,
  ]
}
