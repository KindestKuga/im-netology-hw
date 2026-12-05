variable "cloud_id" {
  type        = string
  description = "https://cloud.yandex.ru/docs/resource-manager/operations/cloud/get-id"
}

variable "folder_id" {
  type        = string
  description = "https://cloud.yandex.ru/docs/resource-manager/operations/folder/get-id"
}

variable "default_zone" {
  type        = string
  default     = "ru-central1-a"
  description = "https://cloud.yandex.ru/docs/overview/concepts/geo-scope"
}
variable "default_cidr" {
  type        = list(string)
  default     = ["10.0.1.0/24"]
  description = "https://cloud.yandex.ru/docs/vpc/operations/subnet-create"
}

variable "vpc_name" {
  type        = string
  default     = "netology-058-develop"
  description = "VPC network & subnet name"
}

variable "vm_image_id" {
  type    = string
  default = null
}

variable "vm_image_family" {
  type    = string
  default = "ubuntu-2004-lts"
}

variable "vms_resources" {
  type = map(object({
    cores         = number
    memory        = number
    core_fraction = number
    hdd_size      = number
    hdd_type      = string
  }))

  default = {
    web = {
      cores         = 2
      memory        = 1
      core_fraction = 5
      hdd_size      = 10
      hdd_type      = "network-hdd"
    }
    db = {
      cores         = 2
      memory        = 2
      core_fraction = 20
      hdd_size      = 10
      hdd_type      = "network-hdd"
    }
  }

  validation {
    condition     = toset(keys(var.vms_resources)) == toset(["web", "db"])
    error_message = "vms_resources must have exactly the web and db keys."
  }
}

variable "metadata" {
  type        = map(string)
  description = "Shared instance metadata: ssh-keys and serial-port-enable."

  validation {
    condition     = try(var.metadata["serial-port-enable"] == "1" && startswith(var.metadata["ssh-keys"], "ubuntu:ssh-") && var.metadata["enable-oslogin"] == "false", false)
    error_message = "Enable the serial port, use an ubuntu:ssh-* public key, and do not enable OS Login for this lab."
  }
}
