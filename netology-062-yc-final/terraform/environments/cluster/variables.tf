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
    condition     = var.lockbox.profile == "cluster"
    error_message = "Use the cluster launcher for this deployment root."
  }
}

variable "name" {
  description = "Prefix for lab resources."
  type        = string
  default     = "netology-final-cluster"
}

variable "manager_zones" {
  description = "Zones for the three logical manager slots; changing a zone can replace its VM and subnet."
  type        = map(string)
  nullable    = false
  default = {
    manager-1 = "ru-central1-a"
    manager-2 = "ru-central1-d"
    manager-3 = "ru-central1-e"
  }

  validation {
    condition = toset(keys(var.manager_zones)) == toset(["manager-1", "manager-2", "manager-3"]) && (
      length(toset(values(var.manager_zones))) == 3 &&
      alltrue([for zone in values(var.manager_zones) : can(regex("^ru-central1-[a-z]$", zone))])
    )
    error_message = "Set manager-1, manager-2 and manager-3 to three distinct ru-central1 zones."
  }
}

variable "mysql_zones" {
  description = "MySQL placement by logical host; add mysql-3 for a third private host."
  type        = map(string)
  nullable    = false
  default = {
    mysql-1 = "ru-central1-a"
    mysql-2 = "ru-central1-d"
  }

  validation {
    condition = contains(keys(var.mysql_zones), "mysql-1") && contains(keys(var.mysql_zones), "mysql-2") && (
      length(setsubtract(toset(keys(var.mysql_zones)), toset(["mysql-1", "mysql-2", "mysql-3"]))) == 0 &&
      length(toset(values(var.mysql_zones))) == length(var.mysql_zones) &&
      alltrue([for zone in values(var.mysql_zones) : can(regex("^ru-central1-[a-z]$", zone))])
    )
    error_message = "Set mysql-1 and mysql-2 and optionally mysql-3, each in a distinct ru-central1 zone."
  }
}

variable "bastion_zone" {
  description = "Zone for the SSH bastion, its address and subnet."
  type        = string
  default     = "ru-central1-a"
}

variable "nlb_ip_zone" {
  description = "Zone in which to reserve the NLB public IP; does not restrict listener availability."
  type        = string
  default     = "ru-central1-a"
}

variable "ssh_cidr" {
  description = "Operator's public IPv4 address with /32."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_cidr)) && endswith(var.ssh_cidr, "/32")
    error_message = "Set ssh_cidr to one IPv4 address with a /32 suffix."
  }
}

variable "ssh_public_key" {
  description = "Contents of the operator's SSH .pub file."
  type        = string
}

variable "vm" {
  description = "Platform, size and Ubuntu image for the manager VMs."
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