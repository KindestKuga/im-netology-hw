terraform {
  required_version = "~> 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "2.5.3"
    }
  }
}

resource "local_file" "lab" {
  filename        = "${path.module}/netology-061.txt"
  content         = "netology-061\n"
  file_permission = "0600"
}