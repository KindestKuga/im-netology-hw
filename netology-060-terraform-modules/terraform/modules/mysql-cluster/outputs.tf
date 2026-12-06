output "id" {
  value = yandex_mdb_mysql_cluster.this.id
}

output "host_count" {
  value = length(yandex_mdb_mysql_cluster.this.host)
}
