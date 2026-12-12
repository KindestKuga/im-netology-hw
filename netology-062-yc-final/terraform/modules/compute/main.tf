data "yandex_compute_image" "ubuntu" {
  family = var.vm.image_family
}

resource "yandex_vpc_address" "public_ipv4" {
  count = var.public_ipv4 ? 1 : 0
  name  = "${var.name}-ip"

  external_ipv4_address {
    zone_id = var.zone
  }
}

resource "yandex_compute_instance" "node" {
  name               = var.name
  hostname           = var.name
  zone               = var.zone
  platform_id        = var.vm.platform_id
  service_account_id = var.service_account_id

  resources {
    cores         = var.vm.cores
    memory        = var.vm.memory_gb
    core_fraction = var.vm.core_fraction
  }

  scheduling_policy {
    preemptible = var.vm.preemptible
  }

  boot_disk {
    initialize_params {
      name     = "${var.name}-boot"
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.vm.disk_gb
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = var.subnet_id
    security_group_ids = [var.security_group_id]
    ip_address         = var.internal_ip
    nat                = var.public_ipv4
    nat_ip_address     = local.public_ip
  }

  metadata = {
    enable-oslogin = "false"
    user-data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      ssh_public_key = jsonencode(trimspace(var.ssh_public_key))
      ssh_hardening  = jsonencode(file("${path.module}/sshd-hardening.conf"))
      install_docker = var.install_docker
    })
  }
}
