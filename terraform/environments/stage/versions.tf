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
  # For local runs: terraform init -backend-config="bucket=chaiyn-tf-state" -backend-config="prefix=stage"
  backend "gcs" {}
}
