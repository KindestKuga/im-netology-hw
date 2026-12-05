variable "lab_name" {
  type        = string
  default     = "netology-059"
  description = "Name prefix for network, security groups and disks; also the lab label."
}

variable "zone" {
  type    = string
  default = "ru-central1-a"
}

variable "subnet_cidr" {
  type    = string
  default = "10.59.0.0/24"

  validation {
    condition     = can(cidrnetmask(var.subnet_cidr)) && try(tonumber(split("/", var.subnet_cidr)[1]) <= 28, false)
    error_message = "Use an IPv4 subnet with prefix /28 or shorter so the bastion and lab hosts fit."
  }
}

variable "trusted_ssh_cidr" {
  type        = string
  description = "Castle's public IPv4 address with /32."

  validation {
    condition     = can(cidrnetmask(var.trusted_ssh_cidr)) && endswith(var.trusted_ssh_cidr, "/32")
    error_message = "Specify a single trusted public IPv4 address as x.x.x.x/32."
  }
}

variable "image_id" {
  type        = string
  description = "ID of the selected public Ubuntu image. Use the same image ID for both phases."

  validation {
    condition     = trimspace(var.image_id) != ""
    error_message = "Select a public Ubuntu image ID before planning."
  }
}

variable "platform_id" {
  type    = string
  default = "standard-v2"
}

variable "core_fraction" {
  type    = number
  default = 5
}

variable "boot_disk_type" {
  type    = string
  default = "network-hdd"
}

variable "ssh_user" {
  type    = string
  default = "ubuntu"

  validation {
    condition     = can(regex("^[a-z_][a-z0-9_-]*$", var.ssh_user))
    error_message = "ssh_user must be a valid Linux login."
  }
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/id_rsa.pub"

  validation {
    condition     = endswith(var.ssh_public_key_path, ".pub")
    error_message = "Specify the .pub file, never the private SSH key."
  }
}

variable "nat" {
  type        = bool
  default     = false
  description = "Give the five lab VMs public IPv4 addresses. If false, create one bastion instead."
}

variable "run_ansible" {
  type        = bool
  default     = false
  description = "Run the SSH check playbook on the controller during apply."
}

variable "web_count" {
  type    = number
  default = 2
}

variable "small_vm" {
  type = object({
    cpu         = number
    ram         = number
    disk_volume = number
  })
  default = { cpu = 2, ram = 1, disk_volume = 10 }
}

variable "each_vm" {
  type = list(object({
    vm_name     = string
    cpu         = number
    ram         = number
    disk_volume = number
  }))
  default = [
    { vm_name = "main", cpu = 4, ram = 2, disk_volume = 12 },
    { vm_name = "replica", cpu = 2, ram = 1, disk_volume = 10 },
  ]
}

variable "storage_disks" {
  type = object({
    count = number
    size  = number
    type  = string
  })
  default = { count = 3, size = 1, type = "network-hdd" }
}
