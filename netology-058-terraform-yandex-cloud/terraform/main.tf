data "yandex_compute_image" "ubuntu" {
  family   = var.vm_image_id == null ? var.vm_image_family : null
  image_id = var.vm_image_id
}

resource "yandex_compute_instance" "platform" {
  name        = local.vm_web_name
  platform_id = var.vm_web_platform_id
  resources {
    cores         = var.vms_resources["web"].cores
    memory        = var.vms_resources["web"].memory
    core_fraction = var.vms_resources["web"].core_fraction
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = max(var.vms_resources["web"].hdd_size, data.yandex_compute_image.ubuntu.min_disk_size)
      type     = var.vms_resources["web"].hdd_type
    }
  }
  scheduling_policy {
    preemptible = var.vm_web_preemptible
  }
  network_interface {
    subnet_id          = yandex_vpc_subnet.develop.id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.lab.id]
  }

  metadata = var.metadata
}

resource "yandex_compute_instance" "platform_db" {
  name        = local.vm_db_name
  platform_id = var.vm_db_platform_id
  zone        = var.vm_db_zone
  resources {
    cores         = var.vms_resources["db"].cores
    memory        = var.vms_resources["db"].memory
    core_fraction = var.vms_resources["db"].core_fraction
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = max(var.vms_resources["db"].hdd_size, data.yandex_compute_image.ubuntu.min_disk_size)
      type     = var.vms_resources["db"].hdd_type
    }
  }
  scheduling_policy {
    preemptible = var.vm_db_preemptible
  }
  network_interface {
    subnet_id          = yandex_vpc_subnet.db.id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.lab.id]
  }

  metadata = var.metadata
}
