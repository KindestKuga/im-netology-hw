resource "yandex_compute_disk" "storage" {
  count  = var.storage_disks.count
  name   = "${var.lab_name}-storage-${count.index + 1}"
  labels = local.labels
  zone   = var.zone
  type   = var.storage_disks.type
  size   = var.storage_disks.size
}

resource "yandex_compute_instance" "storage" {
  name                      = "storage"
  hostname                  = "storage"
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

  dynamic "secondary_disk" {
    for_each = yandex_compute_disk.storage
    content {
      disk_id     = secondary_disk.value.id
      device_name = "data-${secondary_disk.key + 1}"
      auto_delete = false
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
