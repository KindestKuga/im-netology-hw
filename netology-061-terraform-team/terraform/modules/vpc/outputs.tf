output "network_id" {
  description = "ID of the managed VPC."
  value       = yandex_vpc_network.this.id
}

output "subnets" {
  description = "Subnet ID, name, zone and IPv4 CIDRs keyed by availability zone."
  value = {
    for zone, subnet in yandex_vpc_subnet.this : zone => {
      id             = subnet.id
      name           = subnet.name
      zone           = subnet.zone
      v4_cidr_blocks = subnet.v4_cidr_blocks
    }
  }
}
