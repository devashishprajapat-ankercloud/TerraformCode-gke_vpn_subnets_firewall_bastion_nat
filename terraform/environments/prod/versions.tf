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

  # Backend is configured at runtime via -backend-config in CI.
  # For local runs: terraform init -backend-config="bucket=YOUR-BUCKET" -backend-config="prefix=prod/gke"
  backend "gcs" {}
}
