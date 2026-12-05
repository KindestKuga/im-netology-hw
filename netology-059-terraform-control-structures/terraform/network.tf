locals {
  labels         = { lab = var.lab_name }
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
  vm_metadata    = { ssh-keys = "${var.ssh_user}:${local.ssh_public_key}" }
}

resource "yandex_vpc_network" "lab" {
  name   = var.lab_name
  labels = local.labels
}

resource "yandex_vpc_subnet" "lab" {
  name           = var.lab_name
  labels         = local.labels
  network_id     = yandex_vpc_network.lab.id
  zone           = var.zone
  v4_cidr_blocks = [var.subnet_cidr]
}
