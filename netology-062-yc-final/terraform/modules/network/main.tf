resource "yandex_vpc_network" "lab" {
  name = var.name
}

resource "yandex_vpc_subnet" "workload" {
  for_each = {
    web = { zone = var.web_zone, cidr = var.web_cidr }
    db  = { zone = var.db_zone, cidr = var.db_cidr }
  }

  name           = "${var.name}-${each.key}-${each.value.zone}"
  zone           = each.value.zone
  network_id     = yandex_vpc_network.lab.id
  v4_cidr_blocks = [each.value.cidr]
}

resource "yandex_vpc_security_group" "web" {
  name       = "${var.name}-web"
  network_id = yandex_vpc_network.lab.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.ssh_cidr]
  }

  ingress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  # OS updates, registry pulls and connections to MySQL.
  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}