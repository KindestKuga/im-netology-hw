locals {
  ssh_source = var.nat ? var.trusted_ssh_cidr : "${yandex_compute_instance.bastion[0].network_interface[0].ip_address}/32"

  ingress_rules = {
    ssh   = { port = 22, cidr = local.ssh_source }
    http  = { port = 80, cidr = var.subnet_cidr }
    https = { port = 443, cidr = var.subnet_cidr }
  }
}

resource "yandex_vpc_security_group" "lab" {
  name       = "${var.lab_name}-hosts"
  labels     = local.labels
  network_id = yandex_vpc_network.lab.id

  dynamic "ingress" {
    for_each = local.ingress_rules
    content {
      protocol       = "TCP"
      description    = ingress.key
      port           = ingress.value.port
      v4_cidr_blocks = [ingress.value.cidr]
    }
  }

  egress {
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}

resource "yandex_vpc_security_group" "bastion" {
  count      = var.nat ? 0 : 1
  name       = "${var.lab_name}-bastion"
  labels     = local.labels
  network_id = yandex_vpc_network.lab.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.trusted_ssh_cidr]
  }

  egress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.subnet_cidr]
  }
}
