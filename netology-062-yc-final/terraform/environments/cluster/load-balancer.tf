locals {
  web_ports = { http = 80, https = 443 }
}

resource "yandex_vpc_address" "ingress" {
  name = "${var.name}-nlb-ip-${var.nlb_ip_zone}"

  external_ipv4_address {
    zone_id = var.nlb_ip_zone
  }
}

resource "yandex_lb_target_group" "managers" {
  name = "${var.name}-managers"

  dynamic "target" {
    for_each = module.manager
    content {
      subnet_id = yandex_vpc_subnet.manager[target.key].id
      address   = target.value.internal_ip
    }
  }
}

resource "yandex_lb_network_load_balancer" "ingress" {
  name = "${var.name}-nlb"
  type = "external"

  dynamic "listener" {
    for_each = local.web_ports
    content {
      name        = listener.key
      protocol    = "tcp"
      port        = listener.value
      target_port = listener.value

      external_address_spec {
        address    = one(yandex_vpc_address.ingress.external_ipv4_address).address
        ip_version = "ipv4"
      }
    }
  }

  attached_target_group {
    target_group_id = yandex_lb_target_group.managers.id

    healthcheck {
      name = "http-ready"

      # /readyz opens a TLS MySQL connection and runs a SELECT. This allows a
      # normal probe to finish, but is not a bound on the connector's combined I/O time.
      interval            = 10
      timeout             = 5
      healthy_threshold   = 2
      unhealthy_threshold = 2

      http_options {
        port = 80
        path = "/readyz"
      }
    }
  }
}