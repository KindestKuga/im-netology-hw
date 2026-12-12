variable "folder_id" {
  description = "Dedicated Yandex Cloud lab folder ID."
  type        = string
}

variable "lockbox" {
  description = "Non-secret binding written by the launcher into the saved plan."
  type = object({
    profile    = string
    secret_id  = string
    version_id = string
  })
  nullable = false

  validation {
    condition     = var.lockbox.profile == "standalone"
    error_message = "Use the standalone launcher for this deployment root."
  }
}

variable "name" {
  description = "Prefix for lab resources."
  type        = string
  default     = "netology-final-standalone"
}

variable "web_zone" {
  description = "Zone for the web VM, its subnet and reserved IPv4."
  type        = string
  default     = "ru-central1-a"
}

variable "db_zone" {
  description = "Zone for the MySQL host and its subnet."
  type        = string
  default     = "ru-central1-a"
}

variable "web_cidr" {
  type    = string
  default = "10.70.10.0/24"
}

variable "db_cidr" {
  type    = string
  default = "10.70.20.0/24"
}

variable "ssh_cidr" {
  description = "Operator's public IPv4 address with /32."
  type        = string
}

variable "ssh_public_key" {
  description = "Contents of the operator's SSH .pub file."
  type        = string
}

variable "vm" {
  description = "Platform, size and Ubuntu image for the web VM."
  type = object({
    platform_id   = optional(string, "standard-v3")
    image_family  = optional(string, "ubuntu-2404-lts")
    cores         = optional(number, 2)
    memory_gb     = optional(number, 2)
    core_fraction = optional(number, 20)
    disk_gb       = optional(number, 20)
    preemptible   = optional(bool, false)
  })
  default = {}
}

variable "mysql" {
  description = "MySQL version, per-host sizing and daily cluster backups (UTC)."
  type = object({
    version                   = optional(string, "8.0")
    preset                    = optional(string, "s2.micro")
    disk_type                 = optional(string, "network-hdd")
    disk_gb                   = optional(number, 10)
    backup_retain_period_days = optional(number, 7)
    backup_window_start = optional(object({
      hours   = optional(number, 3)
      minutes = optional(number, 0)
    }), {})
  })
  default  = {}
  nullable = false
}

variable "db_name" {
  type    = string
  default = "virtd"
}

variable "db_user" {
  type    = string
  default = "app"
}

variable "db_password" {
  description = "Supplied by scripts/terraform-lockbox, not in a tfvars file."
  type        = string
  ephemeral   = true
  sensitive   = true
  nullable    = false
}

variable "enable_schema_user" {
  description = "Enable only while initializing the database schema."
  type        = bool
  default     = false
}

variable "schema_password" {
  description = "Temporary password from TF_VAR_schema_password when creating schema_init."
  type        = string
  ephemeral   = true
  sensitive   = true
  default     = null
}