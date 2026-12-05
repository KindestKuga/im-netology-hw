resource "yandex_vpc_network" "lab" {
  name = local.name
}

resource "yandex_vpc_subnet" "lab" {
  name           = local.name
  zone           = var.zone
  network_id     = yandex_vpc_network.lab.id
  v4_cidr_blocks = ["10.57.0.0/24"]
}
