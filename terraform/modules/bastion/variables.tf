# ==============================================================================
# Module: bastion — input variables
# ==============================================================================

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region where the bastion resides (must match the GKE cluster region)"
  type        = string
}

variable "zone" {
  description = "Single zone within the region for the bastion VM (e.g. asia-south1-a)"
  type        = string
  default     = "asia-south1-a"
}

variable "environment" {
  description = "Environment label applied to resources (stage / prod)"
  type        = string
}

variable "vpc_name" {
  description = "Name of the VPC network. Used to attach firewall rules and the bastion subnet."
  type        = string
}

variable "bastion_subnet_cidr" {
  description = <<-EOT
    CIDR for the dedicated bastion subnet.
    Must be inside the VPC CIDR and must NOT overlap the GKE node subnet.
    A /28 (16 IPs, 14 usable) is sufficient — one bastion uses one IP.
    Stage example: 10.200.30.0/28
    Prod example:  10.100.30.0/28
  EOT
  type        = string
}

variable "bastion_name" {
  description = "Name of the bastion VM and prefix for all related resources"
  type        = string
  default     = "ximkart-stage-bastion"
}

variable "bastion_tag" {
  description = "Network tag applied to the bastion VM. All bastion firewall rules target this tag."
  type        = string
  default     = "bastion-host"
}

variable "bastion_sa_id" {
  description = "account_id for the bastion service account. Must be ≤ 28 chars, lowercase alphanumeric + hyphens."
  type        = string
  default     = "ximkart-stage-bastion-sa"
}

variable "machine_type" {
  description = "VM machine type for the bastion. e2-medium (2 vCPU / 4 GB) is sufficient for CLI tooling."
  type        = string
  default     = "e2-medium"
}

variable "boot_image" {
  description = "Boot disk image. Debian 12 LTS is recommended — well-supported by apt repos for gcloud and terraform."
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "disk_size_gb" {
  description = "Boot disk size in GB. 20 GB covers OS + gcloud + kubectl + terraform + logs."
  type        = number
  default     = 20
}

variable "master_ipv4_cidr_block" {
  description = "GKE control plane CIDR. Egress to this CIDR on TCP 443 is explicitly allowed for kubectl."
  type        = string
}

variable "cluster_name" {
  description = "GKE cluster name. Used in the startup script to run get-credentials."
  type        = string
}

variable "ops_user_identity" {
  description = <<-EOT
    GCP IAM identity that will SSH into the bastion via IAP.
    Format: "user:email@domain.com" or "serviceAccount:sa@project.iam.gserviceaccount.com"
    This principal receives:
      - roles/iap.tunnelResourceAccessor  (on this instance)
      - roles/compute.osAdminLogin        (on this instance)
      - roles/iam.serviceAccountUser      (on the bastion SA)
    Find your identity: gcloud auth list
    Example: "user:devashish@example.com"
  EOT
  type        = string
}
