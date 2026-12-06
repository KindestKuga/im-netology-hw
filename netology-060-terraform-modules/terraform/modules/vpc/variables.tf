variable "name" {
  description = "VPC name and subnet name prefix."
  type        = string
}

variable "subnets" {
  description = "One IPv4 subnet per zone (zone and CIDR)."
  type = list(object({
    zone = string
    cidr = string
  }))

  validation {
    condition = (
      length(var.subnets) > 0 &&
      length(distinct([for subnet in var.subnets : subnet.zone])) == length(var.subnets) &&
      alltrue([for subnet in var.subnets : can(cidrnetmask(subnet.cidr))])
    )
    error_message = "Specify at least one IPv4 subnet and do not repeat zones."
  }
}
