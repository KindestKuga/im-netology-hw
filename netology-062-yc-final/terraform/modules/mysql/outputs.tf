output "cluster_id" {
  value = yandex_mdb_mysql_cluster.application.id
}

output "db_host" {
  value = length(var.hosts) == 1 ? one(yandex_mdb_mysql_cluster.application.host).fqdn : "c-${yandex_mdb_mysql_cluster.application.id}.rw.mdb.yandexcloud.net"
}

output "db_name" {
  value = yandex_mdb_mysql_database.application.name
}

output "db_user" {
  value = yandex_mdb_mysql_user.app.name
}

output "lockbox_version_id" {
  value      = var.lockbox_version_id
  depends_on = [yandex_mdb_mysql_user.app]
}
