variable "name" {
  type = string
}

variable "network_id" {
  type = string
}

variable "ha" {
  type    = bool
  default = false
}

variable "hosts" {
  description = "Host placements. Single-host mode uses the first entry."
  type = list(object({
    zone      = string
    subnet_id = string
  }))
  validation {
    condition     = length(var.hosts) > 0
    error_message = "At least one host placement is required."
  }
}

variable "environment" {
  type    = string
  default = "PRODUCTION"
}

variable "mysql_version" {
  type    = string
  default = "8.0"
}

variable "resources" {
  type = object({
    preset    = optional(string, "s2.micro")
    disk_type = optional(string, "network-hdd")
    disk_gb   = optional(number, 10)
  })
  default = {}
}
