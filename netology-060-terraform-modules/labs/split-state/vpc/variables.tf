variable "lab_name" {
  description = "Lab resource name prefix."
  type        = string
  default     = "netology-060-split"
}

variable "subnets" {
  description = "One IPv4 subnet per zone."
  type = list(object({
    zone = string
    cidr = string
  }))
  default = [{ zone = "ru-central1-a", cidr = "10.60.1.0/24" }]
}

variable "ssh_cidr" {
  description = "Source IPv4 CIDR for SSH."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.ssh_cidr)) && var.ssh_cidr != "0.0.0.0/0" && can(regex("/[1-9][0-9]*$", var.ssh_cidr))
    error_message = "Use a valid IPv4 CIDR for SSH, not 0.0.0.0/0."
  }
}
