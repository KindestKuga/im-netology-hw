output "vm_info" {
  description = "Name, ID and internal FQDN of the web and database VMs."
  value = [for vm in concat(yandex_compute_instance.web, values(yandex_compute_instance.db)) : {
    name = vm.name
    id   = vm.id
    fqdn = vm.fqdn
  }]
}

output "bastion_public_ip" {
  value = local.bastion_public_ip
}
