resource "yandex_vpc_security_group" "db" {
  name       = var.security_group_name
  network_id = var.network_id

  # Replies do not need an egress rule: security groups are stateful.
  ingress {
    protocol          = "TCP"
    port              = 3306
    security_group_id = var.client_sg_id
  }
}

resource "yandex_mdb_mysql_cluster" "application" {
  name                = var.name
  network_id          = var.network_id
  security_group_ids  = [yandex_vpc_security_group.db.id]
  environment         = "PRODUCTION"
  version             = var.mysql.version
  deletion_protection = false

  backup_retain_period_days = var.mysql.backup_retain_period_days

  backup_window_start {
    hours   = var.mysql.backup_window_start.hours
    minutes = var.mysql.backup_window_start.minutes
  }

  resources {
    resource_preset_id = var.mysql.preset
    disk_type_id       = var.mysql.disk_type
    disk_size          = var.mysql.disk_gb
  }

  dynamic "host" {
    for_each = var.hosts

    content {
      name             = host.key
      zone             = host.value.zone
      subnet_id        = host.value.subnet_id
      assign_public_ip = false
    }
  }
}

resource "yandex_mdb_mysql_database" "application" {
  cluster_id = yandex_mdb_mysql_cluster.application.id
  name       = var.db_name
}

resource "yandex_mdb_mysql_user" "app" {
  cluster_id  = yandex_mdb_mysql_cluster.application.id
  name        = var.db_user
  password_wo = var.db_password

  # The provider updates on any change, not only on an increase. Keep the
  # SHA-256-derived marker positive and within the SDK's 32-bit int range.
  password_wo_version   = (parseint(substr(sha256(var.lockbox_version_id), 0, 8), 16) % 2147483647) + 1
  authentication_plugin = "CACHING_SHA2_PASSWORD"

  permission {
    database_name = yandex_mdb_mysql_database.application.name
    roles         = ["SELECT", "INSERT"]
  }
}

resource "yandex_mdb_mysql_user" "schema" {
  count                 = var.enable_schema_user ? 1 : 0
  cluster_id            = yandex_mdb_mysql_cluster.application.id
  name                  = "schema_init"
  password_wo           = var.schema_password
  password_wo_version   = 1
  authentication_plugin = "CACHING_SHA2_PASSWORD"

  permission {
    database_name = yandex_mdb_mysql_database.application.name
    roles         = ["CREATE"]
  }
}
