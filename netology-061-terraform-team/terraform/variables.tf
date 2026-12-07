variable "lab_name" {
  description = "Name prefix for this lab's resources."
  type        = string
  default     = "netology-061"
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
  description = "Trusted IPv4 source for SSH, normally the operator's public IP /32."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.ssh_cidr)) && var.ssh_cidr != "0.0.0.0/0" && can(regex("/[1-9][0-9]*$", var.ssh_cidr))
    error_message = "Specify a trusted IPv4 CIDR, not a route open to everyone."
  }
}

variable "vm_zone" {
  type    = string
  default = "ru-central1-a"
}

variable "ssh_public_key" {
  description = "Contents of your SSH .pub file, not the private key."
  type        = string
  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521)) [A-Za-z0-9+/]+=*( [^\\r\\n]*)?$", var.ssh_public_key))
    error_message = "Supply one OpenSSH public key line."
  }
}

variable "vm" {
  type = object({
    image_family  = optional(string, "ubuntu-2404-lts-oslogin")
    boot_disk_gb  = optional(number, 20)
    cores         = optional(number, 2)
    memory_gb     = optional(number, 2)
    core_fraction = optional(number, 20)
  })
  default = {}

  validation {
    condition     = contains([20, 50, 100], var.vm.core_fraction)
    error_message = "The pinned standard-v3 platform supports 20, 50 or 100 percent CPU."
  }
}
