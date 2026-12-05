resource "yandex_compute_instance" "db" {
  for_each                  = { for vm in var.each_vm : vm.vm_name => vm }
  name                      = each.key
  hostname                  = each.key
  labels                    = local.labels
  zone                      = var.zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true
  metadata                  = local.vm_metadata

  resources {
    cores         = each.value.cpu
    memory        = each.value.ram
    core_fraction = var.core_fraction
  }

  boot_disk {
    auto_delete = true
    initialize_params {
      image_id = var.image_id
      type     = var.boot_disk_type
      size     = each.value.disk_volume
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.lab.id
    nat                = var.nat
    security_group_ids = [yandex_vpc_security_group.lab.id]
  }

  scheduling_policy {
    preemptible = true
  }
}
