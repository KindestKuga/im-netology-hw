terraform {
  required_version = "~> 1.15.9"

  backend "local" {}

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

variable "folder_id" {
  description = "Dedicated lab folder for this environment."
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

variable "name" {
  description = "Prefix for the backend account and the DB secret."
  type        = string
}

resource "yandex_storage_bucket" "state" {
  bucket        = var.bucket_name
  folder_id     = var.folder_id
  max_size      = 1073741824 # 1 GiB for state history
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
  name = "${var.name}-state"
}

# The backend needs object deletion to release its S3 lockfile.
resource "yandex_storage_bucket_iam_binding" "state" {
  bucket  = yandex_storage_bucket.state.bucket
  role    = "storage.editor"
  members = ["serviceAccount:${yandex_iam_service_account.state.id}"]
}

resource "yandex_iam_service_account_static_access_key" "state" {
  service_account_id = yandex_iam_service_account.state.id
}

resource "yandex_lockbox_secret" "db" {
  name = "${var.name}-db"

  # Configure generation; the separate version resource triggers it.
  password_payload_specification {
    password_key        = "password"
    length              = 32
    include_punctuation = false
  }
}

resource "yandex_lockbox_secret_version" "db" {
  secret_id = yandex_lockbox_secret.db.id
  # Omit entries: Lockbox generates the value; it is not stored in state.
}

output "bucket_name" {
  value = yandex_storage_bucket.state.bucket
}

output "access_key_id" {
  value     = yandex_iam_service_account_static_access_key.state.access_key
  sensitive = true
}

output "secret_key" {
  value     = yandex_iam_service_account_static_access_key.state.secret_key
  sensitive = true
}

output "db_secret_id" {
  value = yandex_lockbox_secret.db.id
}

output "db_secret_version_id" {
  value = yandex_lockbox_secret_version.db.id
}
