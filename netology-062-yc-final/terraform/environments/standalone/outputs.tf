output "public_ip" {
  value = module.web_vm.public_ip
}

output "instance_id" {
  value = module.web_vm.instance_id
}

output "registry_id" {
  value = module.registry.registry_id
}

output "db_host" {
  value = module.mysql.db_host
}

output "db_name" {
  value = module.mysql.db_name
}

output "db_user" {
  value = module.mysql.db_user
}

output "lockbox_version_id" {
  description = "Exact Lockbox version applied to the MySQL runtime user (not the password)."
  value       = module.mysql.lockbox_version_id
}

output "mysql_cluster_id" {
  value = module.mysql.cluster_id
}
