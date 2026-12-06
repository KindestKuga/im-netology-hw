variable "network_name" {
  type    = string
  default = "netology-060-mysql"
}

variable "subnets" {
  type = list(object({
    zone = string
    cidr = string
  }))
  default = [
    { zone = "ru-central1-a", cidr = "10.60.11.0/24" },
    { zone = "ru-central1-d", cidr = "10.60.13.0/24" },
  ]
}

variable "cluster_name" {
  type    = string
  default = "example"
}

variable "ha" {
  type    = bool
  default = false
}

variable "mysql_resources" {
  type = object({
    preset    = optional(string, "s2.micro")
    disk_type = optional(string, "network-hdd")
    disk_gb   = optional(number, 10)
  })
  default = {}
}

variable "enable_db_user" {
  type    = bool
  default = false
}

variable "database_name" {
  type    = string
  default = "test"
}

variable "username" {
  type    = string
  default = "app"
}

variable "db_password" {
  type      = string
  sensitive = true
  ephemeral = true
  validation {
    condition     = try(length(var.db_password) >= 12, false)
    error_message = "Set a unique DB password of at least 12 characters via TF_VAR_db_password."
  }
}

variable "password_version" {
  type    = number
  default = 1
}
