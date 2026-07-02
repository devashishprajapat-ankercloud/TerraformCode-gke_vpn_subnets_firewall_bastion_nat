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
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = [
    {
      cidr_block   = "10.200.0.0/16"
      display_name = "stage-vpc"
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
  description = "Email of the GCP service account for GKE nodes"
  type        = string
}

variable "system_pool_machine_type" {
  type    = string
  default = "e2-standard-2"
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
