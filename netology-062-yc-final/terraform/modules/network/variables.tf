variable "name" {
  description = "Prefix for network resources."
  type        = string
}

variable "web_zone" {
  type = string
}

variable "db_zone" {
  type = string
}

variable "web_cidr" {
  type = string
}

variable "db_cidr" {
  type = string
}

variable "ssh_cidr" {
  description = "Operator IPv4 address in CIDR notation (/32)."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_cidr)) && endswith(var.ssh_cidr, "/32")
    error_message = "Set ssh_cidr to one IPv4 address with a /32 suffix."
  }
}
