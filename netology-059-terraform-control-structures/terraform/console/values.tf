terraform {
  required_version = ">= 1.12.0, < 1.16.0"
}

locals {
  vpc = {
    network_id   = "example-network"
    subnet_ids   = ["subnet-a", "subnet-b", "subnet-c", "subnet-d"]
    subnet_zones = ["ru-central1-a", "ru-central1-b", "ru-central1-c", "ru-central1-d"]
  }

  webservers = [{
    name              = "web-1"
    network_interface = [{ nat_ip_address = "198.51.100.10" }]
    platform_id       = "standard-v2"
  }]
}
