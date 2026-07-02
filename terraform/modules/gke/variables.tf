variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region for the regional GKE cluster"
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
}

variable "description" {
  description = "Description of the GKE cluster"
  type        = string
  default     = "Private regional GKE cluster"
}

variable "network" {
  description = "Self-link of the VPC network"
  type        = string
}

variable "subnetwork" {
  description = "Self-link of the GKE node subnetwork"
  type        = string
}

variable "pods_secondary_range_name" {
  description = "Name of the secondary IP range for pods (must match subnet config)"
  type        = string
}

variable "services_secondary_range_name" {
  description = "Name of the secondary IP range for services (must match subnet config)"
  type        = string
}

variable "master_ipv4_cidr_block" {
  description = "CIDR block for the GKE control plane. Must be /28 and not overlap VPC/pod/svc ranges."
  type        = string
  default     = "172.16.0.0/28"
}

variable "master_authorized_networks" {
  description = "CIDRs allowed to reach the Kubernetes API server"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
}

variable "release_channel" {
  description = "GKE release channel: RAPID, REGULAR, or STABLE"
  type        = string
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "release_channel must be RAPID, REGULAR, or STABLE."
  }
}

variable "deletion_protection" {
  description = "Prevents cluster from being destroyed by Terraform. Set false only when intentionally deleting."
  type        = bool
  default     = true
}

variable "node_service_account" {
  description = "Email of the GCP service account to attach to GKE nodes"
  type        = string
}

variable "environment" {
  description = "Deployment environment label (prod, uat, dev)"
  type        = string
  default     = "prod"
}

variable "node_labels" {
  description = "Common labels applied to all node pools"
  type        = map(string)
  default     = {}
}

variable "node_tags" {
  description = "Network tags applied to GKE nodes — used for firewall rule targeting"
  type        = list(string)
  default     = ["gke-node"]
}

# ------------------------------------------------------------------------------
# System Pool
# ------------------------------------------------------------------------------
variable "system_pool_name" {
  description = "Name of the system node pool"
  type        = string
  default     = "system-pool"
}

variable "system_pool_machine_type" {
  description = "Machine type for system pool nodes"
  type        = string
  default     = "e2-standard-2"
}

variable "system_pool_disk_type" {
  description = "Boot disk type for system pool nodes. Use pd-balanced for stage, pd-ssd for prod."
  type        = string
  default     = "pd-balanced"
}

variable "system_pool_disk_size_gb" {
  description = "Boot disk size in GB for system pool nodes"
  type        = number
  default     = 50
}

variable "system_pool_initial_node_count" {
  description = "Initial nodes per zone in system pool"
  type        = number
  default     = 1
}

variable "system_pool_min_nodes" {
  description = "Minimum nodes per zone for system pool autoscaler"
  type        = number
  default     = 1
}

variable "system_pool_max_nodes" {
  description = "Maximum nodes per zone for system pool autoscaler"
  type        = number
  default     = 3
}

# ------------------------------------------------------------------------------
# Application Pool
# ------------------------------------------------------------------------------
variable "app_pool_name" {
  description = "Name of the application node pool"
  type        = string
  default     = "general-pool"
}

variable "app_pool_machine_type" {
  description = "Machine type for application pool nodes"
  type        = string
  default     = "e2-standard-4"
}

variable "app_pool_disk_type" {
  description = "Boot disk type for app pool nodes. Use pd-balanced for stage, pd-ssd for prod."
  type        = string
  default     = "pd-balanced"
}

variable "app_pool_disk_size_gb" {
  description = "Boot disk size in GB for app pool nodes"
  type        = number
  default     = 50
}

variable "app_pool_initial_node_count" {
  description = "Initial nodes per zone in application pool"
  type        = number
  default     = 1
}

variable "app_pool_min_nodes" {
  description = "Minimum nodes per zone for app pool autoscaler"
  type        = number
  default     = 2
}

variable "app_pool_max_nodes" {
  description = "Maximum nodes per zone for app pool autoscaler"
  type        = number
  default     = 10
}
