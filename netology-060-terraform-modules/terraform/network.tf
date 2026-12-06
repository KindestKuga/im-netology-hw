module "vpc_dev" {
  source  = "./modules/vpc"
  name    = var.lab_name
  subnets = var.subnets
}

resource "yandex_vpc_security_group" "ssh" {
  name       = "${var.lab_name}-ssh"
  network_id = module.vpc_dev.network_id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.ssh_cidr]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}
