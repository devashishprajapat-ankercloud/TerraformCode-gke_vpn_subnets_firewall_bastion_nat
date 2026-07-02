# Stage environment — same module set as prod, with stage-specific values.
# CIDRs: VPC 10.200.0.0/16 | Nodes 10.200.28.0/22 | Pods 10.201.0.0/16 | Svc 10.202.0.0/20

module "vpc" {
  source = "../../modules/vpc"

  project_id   = var.project_id
  vpc_name     = var.vpc_name
  description  = "Stage VPC — ximkart GKE platform (SIT / PRE-PROD)"
  routing_mode = "REGIONAL"
}

module "subnets" {
  source = "../../modules/subnet"

  project_id = var.project_id
  vpc_id     = module.vpc.vpc_id

  subnets = [
    {
      name                  = var.gke_node_subnet_name
      region                = var.region
      cidr                  = var.gke_node_subnet_cidr
      description           = "GKE node subnet — ximkart-stage-gke"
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
      description           = "Reserved subnet for future stage workloads"
      private_google_access = true
      enable_flow_logs      = false
      secondary_ranges      = []
    }
  ]

  depends_on = [module.vpc]
}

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

module "gke" {
  source = "../../modules/gke"

  project_id   = var.project_id
  region       = var.region
  cluster_name = var.cluster_name
  description  = "Private regional GKE cluster — ximkart stage (SIT / PRE-PROD)"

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

  system_pool_name         = "system-pool"
  system_pool_machine_type = var.system_pool_machine_type
  system_pool_min_nodes    = var.system_pool_min_nodes
  system_pool_max_nodes    = var.system_pool_max_nodes

  app_pool_name         = "general-pool"
  app_pool_machine_type = var.app_pool_machine_type
  app_pool_min_nodes    = var.app_pool_min_nodes
  app_pool_max_nodes    = var.app_pool_max_nodes

  depends_on = [module.subnets, module.firewall]
}
