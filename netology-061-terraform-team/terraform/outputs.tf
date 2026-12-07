output "vm_ips" {
  description = "Public SSH addresses by project."
  value = {
    marketing = one(module.marketing_vm.external_ip_address)
    analytics = one(module.analytics_vm.external_ip_address)
  }
}

output "vm_ids" {
  description = "Instance IDs by project."
  value = {
    marketing = one(module.marketing_vm.all).id
    analytics = one(module.analytics_vm.all).id
  }
}

output "network_id" {
  description = "ID of the lab VPC."
  value       = module.vpc_dev.network_id
}
