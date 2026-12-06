terraform {
  required_version = ">= 1.12.0, < 1.16.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "= 0.260.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.75.0"
    }
  }
}

provider "yandex" {}

# AWS renders the module's policy JSON. Yandex manages the bucket.
provider "aws" {
  region                      = "ru-central1"
  skip_region_validation      = true
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

variable "bucket_name" {
  description = "Globally unique Object Storage bucket name."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "Use 3–63 lowercase letters, digits or internal hyphens."
  }
}

module "s3" {
  source = "../../source/external/terraform-yc-s3"

  bucket_name           = var.bucket_name
  max_size              = 1073741824
  default_storage_class = "STANDARD"
  force_destroy         = false
  versioning            = { enabled = true }
  anonymous_access_flags = {
    list        = false
    read        = false
    config_read = false
  }
}

output "bucket_name" {
  value = module.s3.bucket_name
}
