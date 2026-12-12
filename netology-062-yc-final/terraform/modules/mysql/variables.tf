variable "name" {
  type = string
}

variable "hosts" {
  type = map(object({
    zone      = string
    subnet_id = string
  }))
}

variable "network_id" {
  type = string
}

variable "security_group_name" {
  type = string
}

variable "client_sg_id" {
  type = string
}

variable "mysql" {
  type = object({
    version                   = string
    preset                    = string
    disk_type                 = string
    disk_gb                   = number
    backup_retain_period_days = optional(number, 7)
    backup_window_start = optional(object({
      hours   = optional(number, 3)
      minutes = optional(number, 0)
    }), {})
  })
  nullable = false

  validation {
    condition = (
      var.mysql.backup_retain_period_days >= 7 && var.mysql.backup_retain_period_days <= 60 &&
      floor(var.mysql.backup_retain_period_days) == var.mysql.backup_retain_period_days
    )
    error_message = "Set mysql.backup_retain_period_days to a whole number from 7 to 60."
  }

  validation {
    condition = (
      var.mysql.backup_window_start.hours >= 0 && var.mysql.backup_window_start.hours <= 23 &&
      var.mysql.backup_window_start.minutes >= 0 && var.mysql.backup_window_start.minutes <= 59 &&
      floor(var.mysql.backup_window_start.hours) == var.mysql.backup_window_start.hours &&
      floor(var.mysql.backup_window_start.minutes) == var.mysql.backup_window_start.minutes
    )
    error_message = "Set mysql.backup_window_start to whole UTC hours (0–23) and minutes (0–59)."
  }
}

variable "db_name" {
  type = string
}

variable "db_user" {
  type = string

  validation {
    condition     = var.db_user != "schema_init"
    error_message = "schema_init is reserved for the temporary schema user."
  }
}

variable "db_password" {
  description = "Runtime password from the selected Lockbox version."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false
}

variable "lockbox_version_id" {
  description = "Exact Lockbox version ID of the runtime password, from the saved plan binding."
  type        = string
  nullable    = false
}

variable "enable_schema_user" {
  description = "Create schema_init temporarily to initialize the database."
  type        = bool
  default     = false
}

variable "schema_password" {
  description = "Separate one-time password for schema_init."
  type        = string
  sensitive   = true
  ephemeral   = true
  default     = null

  validation {
    condition     = !var.enable_schema_user || try(length(var.schema_password) >= 12 && var.schema_password != var.db_password, false)
    error_message = "When enabling schema_init, supply a separate password of at least 12 characters."
  }
}
