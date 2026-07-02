# ==============================================================================
# versions.tf
# Pins provider and Terraform versions to prevent unintended upgrades.
# ==============================================================================

terraform {
  required_version = ">= 1.9.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 6.0"
    }
  }

  # Uncomment and configure for remote state (recommended for production):
  # backend "gcs" {
  #   bucket = "your-terraform-state-bucket"
  #   prefix = "prod/gke"
  # }
}
