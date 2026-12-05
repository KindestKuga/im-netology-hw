resource "yandex_compute_instance" "web" {
  count                     = var.web_count
  name                      = "web-${count.index + 1}"
  hostname                  = "web-${count.index + 1}"
  labels                    = local.labels
  zone                      = var.zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true
  metadata                  = local.vm_metadata

  resources {
    cores         = var.small_vm.cpu
    memory        = var.small_vm.ram
    core_fraction = var.core_fraction
  }

  boot_disk {
    auto_delete = true
    initialize_params {
      image_id = var.image_id
      type     = var.boot_disk_type
      size     = var.small_vm.disk_volume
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

  depends_on = [yandex_compute_instance.db]
}
