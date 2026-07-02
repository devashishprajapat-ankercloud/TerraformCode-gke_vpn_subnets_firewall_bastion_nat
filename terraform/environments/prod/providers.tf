# ==============================================================================
# providers.tf
# Configures the Google and Google-Beta providers.
#
# google-beta is required for features not yet in the GA provider:
#   - GKE Dataplane V2
#   - Security posture config
#   - Some node pool settings
# ==============================================================================

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project = var.project_id
  region  = var.region
}
