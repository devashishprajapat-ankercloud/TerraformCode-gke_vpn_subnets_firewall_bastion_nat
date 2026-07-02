variable "project_id" {
  description = "GCP Project ID. Set in terraform.tfvars — never hardcode."
  type        = string
}

variable "region" {
  description = "GCP region for all resources"
  type        = string
  default     = "asia-south1"
}

variable "environment" {
  description = "Environment label applied to all resources"
  type        = string
  default     = "stage"
}

variable "vpc_name" {
  type    = string
  default = "ximkart-stage-vpc"
}

variable "gke_node_subnet_name" {
  type    = string
  default = "ximkart-stage-gke-nodes"
}

variable "gke_node_subnet_cidr" {
  type    = string
  default = "10.200.28.0/22"
}

variable "future_subnet_name" {
  type    = string
  default = "ximkart-stage-reserved"
}

variable "future_subnet_cidr" {
  type    = string
  default = "10.200.40.0/24"
}

variable "pods_secondary_range_name" {
  type    = string
  default = "gke-pods"
}

variable "pods_cidr" {
  type    = string
  default = "10.201.0.0/16"
}

variable "services_secondary_range_name" {
  type    = string
  default = "gke-services"
}

variable "services_cidr" {
  type    = string
  default = "10.202.0.0/20"
}

variable "router_name" {
  type    = string
  default = "ximkart-stage-router"
}

variable "nat_name" {
  type    = string
  default = "ximkart-stage-nat"
}

variable "cluster_name" {
  type    = string
  default = "ximkart-stage-gke"
}

variable "master_ipv4_cidr_block" {
  type    = string
  default = "172.16.1.0/28"
}

variable "master_authorized_networks" {
  description = <<-EOT
    CIDRs that may reach the Kubernetes API server.
    Should contain only: VPC CIDR + bastion subnet CIDR.
    Remove all laptop IPs — access goes through IAP bastion instead.
  EOT
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = [
    {
      cidr_block   = "10.200.0.0/16"
      display_name = "stage-vpc"
    },
    {
      cidr_block   = "10.200.32.0/28"
      display_name = "stage-bastion-subnet"
    }
  ]
}

variable "release_channel" {
  type    = string
  default = "REGULAR"
}

variable "deletion_protection" {
  type    = bool
  default = false
}

variable "node_service_account" {
  description = "Email of the GCP service account for GKE nodes (pre-created)"
  type        = string
}

variable "system_pool_machine_type" {
  type    = string
  default = "e2-standard-2"
}

variable "system_pool_disk_type" {
  type    = string
  default = "pd-balanced"
}

variable "system_pool_disk_size_gb" {
  type    = number
  default = 50
}

variable "system_pool_min_nodes" {
  type    = number
  default = 1
}

variable "system_pool_max_nodes" {
  type    = number
  default = 2
}

variable "app_pool_machine_type" {
  type    = string
  default = "e2-standard-2"
}

variable "app_pool_disk_type" {
  type    = string
  default = "pd-balanced"
}

variable "app_pool_disk_size_gb" {
  type    = number
  default = 50
}

variable "app_pool_min_nodes" {
  type    = number
  default = 1
}

variable "app_pool_max_nodes" {
  type    = number
  default = 3
}

variable "node_tags" {
  type    = list(string)
  default = ["ximkart-stage-gke-node"]
}

variable "node_labels" {
  type = map(string)
  default = {
    "managed-by" = "terraform"
    "cluster"    = "ximkart-stage-gke"
  }
}

# ==============================================================================
# Bastion Host variables
# ==============================================================================

variable "bastion_name" {
  description = "Name of the bastion VM and prefix for all related resources"
  type        = string
  default     = "ximkart-stage-bastion"
}

variable "bastion_tag" {
  description = "Network tag applied to the bastion VM for firewall targeting"
  type        = string
  default     = "bastion-host"
}

variable "bastion_sa_id" {
  description = "Service account ID for the bastion (≤ 28 chars)"
  type        = string
  default     = "ximkart-stage-bastion-sa"
}

variable "bastion_zone" {
  description = "Zone within asia-south1 to place the bastion VM"
  type        = string
  default     = "asia-south1-a"
}

variable "bastion_machine_type" {
  description = "Machine type for the bastion. e2-medium is sufficient."
  type        = string
  default     = "e2-medium"
}

variable "bastion_boot_image" {
  description = "Boot image for bastion. Debian 12 LTS."
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "bastion_disk_size_gb" {
  description = "Bastion boot disk size in GB"
  type        = number
  default     = 20
}

variable "bastion_subnet_cidr" {
  description = <<-EOT
    CIDR for the dedicated bastion subnet (separate from GKE node subnet).
    Must be inside the VPC CIDR (10.200.0.0/16) and must not overlap other subnets.
    A /28 gives 14 usable IPs — more than enough for one bastion VM.
  EOT
  type        = string
  default     = "10.200.32.0/28"
}

variable "ops_user_identity" {
  description = <<-EOT
    Your GCP IAM identity for IAP SSH access. Format: "user:email@domain.com"
    Find it: gcloud auth list
    This principal gets IAP tunnel access + OS Login on the bastion.
  EOT
  type        = string
  # No default — must be set explicitly in terraform.tfvars
}
