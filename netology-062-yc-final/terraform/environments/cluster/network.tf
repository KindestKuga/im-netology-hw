locals {
  manager_cidrs = {
    manager-1 = "10.71.10.0/24"
    manager-2 = "10.71.11.0/24"
    manager-3 = "10.71.12.0/24"
  }
  managers = {
    for key, zone in var.manager_zones : key => {
      zone = zone
      cidr = local.manager_cidrs[key]
      ip   = cidrhost(local.manager_cidrs[key], 10)
    }
  }

  db_cidrs = {
    mysql-1 = "10.71.20.0/24"
    mysql-2 = "10.71.21.0/24"
    mysql-3 = "10.71.22.0/24"
  }
}

resource "yandex_vpc_network" "lab" {
  name = var.name
}

resource "yandex_vpc_gateway" "nat" {
  name = "${var.name}-nat"

  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "managers" {
  name       = "${var.name}-manager-egress"
  network_id = yandex_vpc_network.lab.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat.id
  }
}

resource "yandex_vpc_subnet" "manager" {
  for_each = local.managers

  name           = "${var.name}-${each.key}-${each.value.zone}"
  zone           = each.value.zone
  network_id     = yandex_vpc_network.lab.id
  v4_cidr_blocks = [each.value.cidr]
  route_table_id = yandex_vpc_route_table.managers.id
}

resource "yandex_vpc_subnet" "db" {
  for_each = var.mysql_zones

  name           = "${var.name}-${each.key}-${each.value}"
  zone           = each.value
  network_id     = yandex_vpc_network.lab.id
  v4_cidr_blocks = [local.db_cidrs[each.key]]
}

resource "yandex_vpc_subnet" "bastion" {
  name           = "${var.name}-bastion-${var.bastion_zone}"
  zone           = var.bastion_zone
  network_id     = yandex_vpc_network.lab.id
  v4_cidr_blocks = ["10.71.30.0/24"]
}