locals {
  swarm_ports = {
    manager    = { protocol = "TCP", port = 2377 }
    gossip     = { protocol = "TCP", port = 7946 }
    gossip_udp = { protocol = "UDP", port = 7946 }
    overlay    = { protocol = "UDP", port = 4789 }
  }
}

resource "yandex_vpc_security_group" "bastion" {
  name       = "${var.name}-bastion"
  network_id = yandex_vpc_network.lab.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.ssh_cidr]
  }

  egress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [for manager in local.managers : "${manager.ip}/32"]
  }

  # Cloud-init reads the SSH configuration from the metadata service.
  egress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["169.254.169.254/32"]
  }

  egress {
    protocol       = "UDP"
    port           = 53
    v4_cidr_blocks = ["${cidrhost(one(yandex_vpc_subnet.bastion.v4_cidr_blocks), 2)}/32"]
  }
}

resource "yandex_vpc_security_group" "manager" {
  name       = "${var.name}-manager"
  network_id = yandex_vpc_network.lab.id

  ingress {
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.bastion.id
  }

  # NLB preserves client source IPs; public listeners need client CIDRs, not probe CIDRs.
  dynamic "ingress" {
    for_each = local.web_ports
    content {
      protocol       = "TCP"
      port           = ingress.value
      v4_cidr_blocks = ["0.0.0.0/0"]
    }
  }

  ingress {
    protocol          = "TCP"
    port              = 80
    predefined_target = "loadbalancer_healthchecks" # 198.18.235.0/24 and 198.18.248.0/24
  }

  dynamic "ingress" {
    for_each = local.swarm_ports
    content {
      protocol          = ingress.value.protocol
      port              = ingress.value.port
      predefined_target = "self_security_group"
    }
  }

  dynamic "egress" {
    for_each = local.swarm_ports
    content {
      protocol          = egress.value.protocol
      port              = egress.value.port
      predefined_target = "self_security_group"
    }
  }

  # OS packages, registry, Lockbox and certificate services via NAT.
  dynamic "egress" {
    for_each = local.web_ports
    content {
      protocol       = "TCP"
      port           = egress.value
      v4_cidr_blocks = ["0.0.0.0/0"]
    }
  }

  dynamic "egress" {
    for_each = toset(["TCP", "UDP"])
    content {
      protocol       = egress.value
      port           = 53
      v4_cidr_blocks = [for manager in local.managers : "${cidrhost(manager.cidr, 2)}/32"]
    }
  }

  egress {
    protocol       = "UDP"
    port           = 123
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol       = "TCP"
    port           = 3306
    v4_cidr_blocks = [for key in keys(var.mysql_zones) : local.db_cidrs[key]]
  }
}