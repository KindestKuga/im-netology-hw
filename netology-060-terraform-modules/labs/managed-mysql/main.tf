module "vpc" {
  source  = "../../terraform/modules/vpc"
  name    = var.network_name
  subnets = var.subnets
}

module "cluster" {
  source     = "../../terraform/modules/mysql-cluster"
  name       = var.cluster_name
  network_id = module.vpc.network_id
  ha         = var.ha
  resources  = var.mysql_resources
  hosts = [for subnet in var.subnets : {
    zone      = subnet.zone
    subnet_id = module.vpc.subnets[subnet.zone].id
  }]
}

module "db_user" {
  count            = var.enable_db_user ? 1 : 0
  source           = "../../terraform/modules/mysql-db-user"
  cluster_id       = module.cluster.id
  database_name    = var.database_name
  username         = var.username
  password         = var.db_password
  password_version = var.password_version
}

output "cluster_id" {
  value = module.cluster.id
}

output "host_count" {
  value = module.cluster.host_count
}

output "database_name" {
  value = one(module.db_user[*].database_name)
}

output "username" {
  value = one(module.db_user[*].username)
}
