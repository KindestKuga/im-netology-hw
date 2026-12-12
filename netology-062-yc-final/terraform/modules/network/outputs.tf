output "network_id" {
  value = yandex_vpc_network.lab.id
}

output "web_subnet_id" {
  value = yandex_vpc_subnet.workload["web"].id
}

output "db_subnet_id" {
  value = yandex_vpc_subnet.workload["db"].id
}

output "web_sg_id" {
  value = yandex_vpc_security_group.web.id
}
