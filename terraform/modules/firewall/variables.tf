variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "network" {
  description = "Self-link or name of the VPC network"
  type        = string
}

variable "cluster_name" {
  description = "GKE cluster name — used as prefix for firewall rule names"
  type        = string
}

variable "node_tags" {
  description = "Network tags on GKE nodes — firewall rules target these tags"
  type        = list(string)
  default     = ["gke-node"]
}

variable "master_ipv4_cidr_block" {
  description = "Control plane CIDR (/28). Must match the GKE cluster setting."
  type        = string
  default     = "172.16.0.0/28"
}

variable "node_subnet_cidr" {
  description = "Primary CIDR of the GKE node subnet"
  type        = string
}

variable "pods_cidr" {
  description = "Secondary CIDR range used for GKE pods"
  type        = string
}
