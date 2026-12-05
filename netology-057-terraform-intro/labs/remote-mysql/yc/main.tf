terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "0.260.0"
    }
  }
}

provider "yandex" {
  folder_id = var.folder_id
}

variable "folder_id" {
  type        = string
  description = "Yandex Cloud folder ID."
}

variable "zone" {
  type        = string
  default     = "ru-central1-a"
  description = "Availability zone."
}

variable "ssh_cidr" {
  type        = string
  description = "Allowed SSH source (IPv4 /32)."

  validation {
    condition     = can(cidrnetmask(var.ssh_cidr)) && endswith(var.ssh_cidr, "/32")
    error_message = "Use a single IPv4 address with a /32 mask."
  }
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to the SSH public key (.pub)."

  validation {
    condition = (
      endswith(var.ssh_public_key_path, ".pub") &&
      !strcontains(file(pathexpand(var.ssh_public_key_path)), "PRIVATE KEY-----")
    )
    error_message = "Use the SSH public key file (.pub), not the private key."
  }
}

locals {
  name = "netology-057-mysql"
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

resource "yandex_compute_instance" "mysql" {
  name        = local.name
  hostname    = local.name
  platform_id = "standard-v2"
  zone        = var.zone

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 5
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = max(10, data.yandex_compute_image.ubuntu.min_disk_size)
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.lab.id
    security_group_ids = [yandex_vpc_security_group.ssh.id]
    nat                = true
  }

  metadata = {
    user-data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      ssh_public_key = jsonencode(trimspace(file(pathexpand(var.ssh_public_key_path))))
    })
  }
}

output "ssh_target" {
  value = "lab@${yandex_compute_instance.mysql.network_interface[0].nat_ip_address}"
}

output "vm_id" {
  value = yandex_compute_instance.mysql.id
}

output "boot_disk_id" {
  value = yandex_compute_instance.mysql.boot_disk[0].disk_id
}
