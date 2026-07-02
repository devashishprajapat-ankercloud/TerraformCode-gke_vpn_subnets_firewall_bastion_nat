variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "vpc_id" {
  description = "Self-link of the VPC network this subnet belongs to"
  type        = string
}

variable "subnets" {
  description = "List of subnet objects to create"
  type = list(object({
    name                  = string
    region                = string
    cidr                  = string
    description           = optional(string, "")
    private_google_access = optional(bool, true)
    enable_flow_logs      = optional(bool, false)
    secondary_ranges = optional(list(object({
      range_name = string
      cidr       = string
    })), [])
  }))
}
