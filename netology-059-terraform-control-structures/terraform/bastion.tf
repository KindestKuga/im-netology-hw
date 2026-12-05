resource "yandex_compute_instance" "bastion" {
  count       = var.nat ? 0 : 1
  name        = "${var.lab_name}-bastion"
  hostname    = "${var.lab_name}-bastion"
  labels      = local.labels
  zone        = var.zone
  platform_id = var.platform_id
  metadata    = local.vm_metadata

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
    nat                = true
    security_group_ids = [yandex_vpc_security_group.bastion[count.index].id]
  }

  scheduling_policy {
    preemptible = true
  }
}
