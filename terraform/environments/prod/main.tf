# ==============================================================================
# main.tf — Production environment root module
#
# Wires together all child modules:
#   vpc → subnet → nat → firewall → gke
#
# Each module is independent except for output references passed as inputs.
# ==============================================================================

# ------------------------------------------------------------------------------
# Module: VPC
# Creates the custom-mode VPC (equivalent to STPL-PROD-VPC in AWS)
# ------------------------------------------------------------------------------
module "vpc" {
  source = "../../modules/vpc"

  project_id   = var.project_id
  vpc_name     = var.vpc_name
  description  = "Production VPC — ximkart GKE platform (migrated from AWS STPL-PROD-VPC)"
  routing_mode = "REGIONAL"
}

# ------------------------------------------------------------------------------
# Module: Subnets
# GKE node subnet:    10.10.30.0/24  (maps to AWS private app subnet ap-south-1a)
# Future-use subnet:  10.10.40.0/24  (maps to AWS private app subnet ap-south-1b)
#
# Secondary ranges on gke-nodes subnet:
#   gke-pods:     10.100.0.0/16  (~65,536 pod IPs)
#   gke-services: 10.101.0.0/20  (~4,096 service IPs)
# ------------------------------------------------------------------------------
module "subnets" {
  source = "../../modules/subnet"

  project_id = var.project_id
  vpc_id     = module.vpc.vpc_id

  subnets = [
    {
      name                  = var.gke_node_subnet_name
      region                = var.region
      cidr                  = var.gke_node_subnet_cidr
      description           = "GKE node subnet — primary nodes subnet for ximkart-prod-gke"
      private_google_access = true
      enable_flow_logs      = true
      secondary_ranges = [
        {
          range_name = var.pods_secondary_range_name
          cidr       = var.pods_cidr
        },
        {
          range_name = var.services_secondary_range_name
          cidr       = var.services_cidr
        }
      ]
    },
    {
      name                  = var.future_subnet_name
      region                = var.region
      cidr                  = var.future_subnet_cidr
      description           = "Reserved subnet for future workloads (10.10.40.0/24)"
      private_google_access = true
      enable_flow_logs      = false
      secondary_ranges      = []
    }
  ]

  depends_on = [module.vpc]
}

# ------------------------------------------------------------------------------
# Module: NAT
# Cloud Router + Cloud NAT for private node outbound access.
# Scoped to the GKE node subnet only (not all-subnets NAT).
# ------------------------------------------------------------------------------
module "nat" {
  source = "../../modules/nat"

  project_id  = var.project_id
  region      = var.region
  vpc_id      = module.vpc.vpc_id
  router_name = var.router_name
  nat_name    = var.nat_name

  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  nat_subnetworks = [
    {
      name                    = module.subnets.subnet_ids[var.gke_node_subnet_name]
      source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
    }
  ]

  min_ports_per_vm               = 64
  enable_dynamic_port_allocation = true
  nat_log_filter                 = "ERRORS_ONLY"

  depends_on = [module.subnets]
}

# ------------------------------------------------------------------------------
# Module: Firewall
# All ingress/egress rules required for GKE operation.
# ------------------------------------------------------------------------------
module "firewall" {
  source = "../../modules/firewall"

  project_id             = var.project_id
  network                = module.vpc.vpc_name
  cluster_name           = var.cluster_name
  node_tags              = var.node_tags
  master_ipv4_cidr_block = var.master_ipv4_cidr_block
  node_subnet_cidr       = var.gke_node_subnet_cidr
  pods_cidr              = var.pods_cidr

  depends_on = [module.vpc]
}

# ------------------------------------------------------------------------------
# Module: GKE
# Private regional cluster with system + application node pools.
# Depends on subnets (for secondary range names) and firewall (rules must exist).
# ------------------------------------------------------------------------------
module "gke" {
  source = "../../modules/gke"

  project_id   = var.project_id
  region       = var.region
  cluster_name = var.cluster_name
  description  = "Private regional GKE cluster — ximkart production (migrated from ECS)"

  network    = module.vpc.vpc_id
  subnetwork = module.subnets.subnet_ids[var.gke_node_subnet_name]

  pods_secondary_range_name     = var.pods_secondary_range_name
  services_secondary_range_name = var.services_secondary_range_name

  master_ipv4_cidr_block     = var.master_ipv4_cidr_block
  master_authorized_networks = var.master_authorized_networks

  release_channel     = var.release_channel
  deletion_protection = var.deletion_protection

  node_service_account = var.node_service_account
  environment          = var.environment
  node_labels          = var.node_labels
  node_tags            = var.node_tags

  # System pool — smaller, stable, runs kube-system only
  system_pool_name         = "system-pool"
  system_pool_machine_type = var.system_pool_machine_type
  system_pool_min_nodes    = var.system_pool_min_nodes
  system_pool_max_nodes    = var.system_pool_max_nodes

  # Application pool — runs Java/Spring Boot APIs migrated from ECS
  app_pool_name         = "general-pool"
  app_pool_machine_type = var.app_pool_machine_type
  app_pool_min_nodes    = var.app_pool_min_nodes
  app_pool_max_nodes    = var.app_pool_max_nodes

  depends_on = [module.subnets, module.firewall]
}
