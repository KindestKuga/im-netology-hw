terraform {
  required_version = ">= 1.12.0, < 1.16.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "= 0.260.0"
    }
  }
}

# YC_TOKEN, YC_CLOUD_ID and YC_FOLDER_ID come from the operator's shell.
provider "yandex" {}
