module "registry" {
  source            = "../../modules/registry"
  name              = var.name
  folder_id         = var.folder_id
  lockbox_secret_id = var.lockbox.secret_id
}

module "manager" {
  for_each = local.managers

  source             = "../../modules/compute"
  name               = "${var.name}-${each.key}-${each.value.zone}"
  zone               = each.value.zone
  vm                 = var.vm
  subnet_id          = yandex_vpc_subnet.manager[each.key].id
  internal_ip        = each.value.ip
  public_ipv4        = false
  security_group_id  = yandex_vpc_security_group.manager.id
  service_account_id = module.registry.service_account_id
  ssh_public_key     = var.ssh_public_key
}

module "bastion" {
  source            = "../../modules/compute"
  name              = yandex_vpc_subnet.bastion.name
  zone              = yandex_vpc_subnet.bastion.zone
  subnet_id         = yandex_vpc_subnet.bastion.id
  security_group_id = yandex_vpc_security_group.bastion.id
  ssh_public_key    = var.ssh_public_key
  install_docker    = false

  vm = {
    image_family  = var.vm.image_family
    cores         = 2
    memory_gb     = 1
    core_fraction = 20
    disk_gb       = 20
    preemptible   = false
  }
}

module "mysql" {
  source              = "../../modules/mysql"
  name                = "${var.name}-mysql"
  mysql               = var.mysql
  network_id          = yandex_vpc_network.lab.id
  security_group_name = "${var.name}-db"
  client_sg_id        = yandex_vpc_security_group.manager.id
  db_name             = var.db_name
  db_user             = var.db_user
  db_password         = var.db_password
  lockbox_version_id  = var.lockbox.version_id
  enable_schema_user  = var.enable_schema_user
  schema_password     = var.schema_password

  hosts = {
    for key, subnet in yandex_vpc_subnet.db : key => { zone = subnet.zone, subnet_id = subnet.id }
  }
}