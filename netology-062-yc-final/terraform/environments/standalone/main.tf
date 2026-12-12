module "network" {
  source   = "../../modules/network"
  name     = var.name
  web_zone = var.web_zone
  db_zone  = var.db_zone
  web_cidr = var.web_cidr
  db_cidr  = var.db_cidr
  ssh_cidr = var.ssh_cidr
}

module "registry" {
  source            = "../../modules/registry"
  name              = var.name
  folder_id         = var.folder_id
  lockbox_secret_id = var.lockbox.secret_id
}

module "web_vm" {
  source             = "../../modules/compute"
  name               = "${var.name}-web-${var.web_zone}"
  zone               = var.web_zone
  vm                 = var.vm
  subnet_id          = module.network.web_subnet_id
  security_group_id  = module.network.web_sg_id
  service_account_id = module.registry.service_account_id
  ssh_public_key     = var.ssh_public_key
}

module "mysql" {
  source              = "../../modules/mysql"
  name                = "${var.name}-mysql"
  mysql               = var.mysql
  network_id          = module.network.network_id
  security_group_name = "${var.name}-db"
  client_sg_id        = module.network.web_sg_id
  db_name             = var.db_name
  db_user             = var.db_user
  db_password         = var.db_password
  lockbox_version_id  = var.lockbox.version_id
  enable_schema_user  = var.enable_schema_user
  schema_password     = var.schema_password

  hosts = {
    mysql-1 = { zone = var.db_zone, subnet_id = module.network.db_subnet_id }
  }
}
