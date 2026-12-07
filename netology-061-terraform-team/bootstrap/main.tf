terraform {
  required_version = "~> 1.12.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "= 0.260.0"
    }
  }
}

provider "yandex" {}

variable "folder_id" {
  description = "Dedicated lab folder for the bucket and its service account."
  type        = string
}

variable "bucket_name" {
  description = "Globally unique Object Storage bucket name."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "Use 3–63 characters: start with a lowercase letter and end with a letter or digit."
  }
}

variable "create_bucket" {
  description = "Set false to use the existing versioned 060 bucket without taking ownership."
  type        = bool
  default     = true
  nullable    = false
}

resource "yandex_storage_bucket" "state" {
  count = var.create_bucket ? 1 : 0

  bucket        = var.bucket_name
  folder_id     = var.folder_id
  max_size      = 1073741824
  force_destroy = false

  anonymous_access_flags {
    read        = false
    list        = false
    config_read = false
  }

  versioning {
    enabled = true
  }
}

resource "yandex_iam_service_account" "state" {
  folder_id = var.folder_id
  name      = "netology-061-state"
}

resource "yandex_resourcemanager_folder_iam_member" "state" {
  folder_id = var.folder_id
  role      = "storage.editor"
  member    = "serviceAccount:${yandex_iam_service_account.state.id}"
}

resource "yandex_iam_service_account_static_access_key" "state" {
  service_account_id = yandex_iam_service_account.state.id
}

output "bucket_name" {
  value = var.create_bucket ? yandex_storage_bucket.state[0].bucket : var.bucket_name
}

output "access_key_id" {
  value     = yandex_iam_service_account_static_access_key.state.access_key
  sensitive = true
}

output "secret_key" {
  value     = yandex_iam_service_account_static_access_key.state.secret_key
  sensitive = true
}

output "backend_config" {
  value = "bucket = ${jsonencode(var.create_bucket ? yandex_storage_bucket.state[0].bucket : var.bucket_name)}"
}
