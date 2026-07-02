variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region for the router and NAT"
  type        = string
}

variable "vpc_id" {
  description = "Self-link of the VPC network"
  type        = string
}

variable "router_name" {
  description = "Name of the Cloud Router"
  type        = string
}

variable "router_asn" {
  description = "BGP ASN for the Cloud Router. 64512–65534 are private-use ASNs."
  type        = number
  default     = 64514
}

variable "nat_name" {
  description = "Name of the Cloud NAT"
  type        = string
}

variable "nat_ip_allocate_option" {
  description = "How external IPs are allocated. AUTO_ONLY = Google-managed ephemeral IPs."
  type        = string
  default     = "AUTO_ONLY"

  validation {
    condition     = contains(["AUTO_ONLY", "MANUAL_ONLY"], var.nat_ip_allocate_option)
    error_message = "nat_ip_allocate_option must be AUTO_ONLY or MANUAL_ONLY."
  }
}

variable "source_subnetwork_ip_ranges_to_nat" {
  description = "Which subnets are NAT-ed. LIST_OF_SUBNETWORKS scopes NAT to specific subnets."
  type        = string
  default     = "LIST_OF_SUBNETWORKS"
}

variable "nat_subnetworks" {
  description = "List of subnet self_links to NAT when using LIST_OF_SUBNETWORKS"
  type = list(object({
    name                    = string
    source_ip_ranges_to_nat = list(string)
  }))
  default = []
}

variable "nat_log_filter" {
  description = "NAT log filter: ERRORS_ONLY, TRANSLATIONS_ONLY, or ALL"
  type        = string
  default     = "ERRORS_ONLY"
}

variable "min_ports_per_vm" {
  description = "Minimum TCP/UDP ports allocated per VM for NAT. Increase for high-connection workloads."
  type        = number
  default     = 64
}

variable "enable_dynamic_port_allocation" {
  description = "Dynamically allocate additional ports above min_ports_per_vm on burst"
  type        = bool
  default     = true
}
