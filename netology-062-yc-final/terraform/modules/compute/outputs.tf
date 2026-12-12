locals {
  public_ip = one([for address in yandex_vpc_address.public_ipv4 : one(address.external_ipv4_address).address])
}

output "instance_id" {
  value = yandex_compute_instance.node.id
}

output "public_ip" {
  value = local.public_ip
}

output "internal_ip" {
  value = one(yandex_compute_instance.node.network_interface).ip_address
}
