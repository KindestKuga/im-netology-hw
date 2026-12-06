resource "yandex_mdb_mysql_database" "this" {
  cluster_id = var.cluster_id
  name       = var.database_name
}

resource "yandex_mdb_mysql_user" "app" {
  cluster_id            = var.cluster_id
  name                  = var.username
  password_wo           = var.password
  password_wo_version   = var.password_version
  authentication_plugin = "CACHING_SHA2_PASSWORD"

  permission {
    database_name = yandex_mdb_mysql_database.this.name
    roles         = ["SELECT", "INSERT", "UPDATE", "DELETE"]
  }
}
