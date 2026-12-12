terraform {
  required_version = "~> 1.15.9"

  backend "s3" {
    key    = "standalone/terraform.tfstate"
    region = "ru-central1"

    endpoints = { s3 = "https://storage.yandexcloud.net" }

    use_lockfile                = true
    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
  }

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "= 0.260.0"
    }
  }
}

provider "yandex" {
  folder_id = var.folder_id
}
