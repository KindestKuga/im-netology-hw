resource "yandex_mdb_mysql_cluster" "this" {
  name                = var.name
  network_id          = var.network_id
  environment         = var.environment
  version             = var.mysql_version
  deletion_protection = false

  resources {
    resource_preset_id = var.resources.preset
    disk_type_id       = var.resources.disk_type
    disk_size          = var.resources.disk_gb
  }

  dynamic "host" {
    for_each = { for i, placement in var.hosts : i => placement if i == 0 || var.ha }
    content {
      name             = "mysql-${host.key + 1}"
      zone             = host.value.zone
      subnet_id        = host.value.subnet_id
      assign_public_ip = false
    }
  }

  lifecycle {
    precondition {
      condition     = !var.ha || (length(var.hosts) >= 2 && length(distinct([for host in var.hosts : host.zone])) >= 2)
      error_message = "HA requires at least two placements in different zones."
    }
  }
}
