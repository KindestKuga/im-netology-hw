terraform {
  required_version = "~> 1.12.0"
}

variable "ip" {
  description = "ip-адрес"
  type        = string
  default     = "192.168.0.1"

  validation {
    condition     = can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", var.ip)) && can(cidrhost("${var.ip}/32", 0))
    error_message = "Укажите корректный IPv4-адрес без маски."
  }
}

variable "ips" {
  description = "список ip-адресов"
  type        = list(string)
  default     = ["192.168.0.1", "1.1.1.1", "127.0.0.1"]

  validation {
    condition = var.ips == null ? false : alltrue([
      for ip in var.ips : can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", ip)) && can(cidrhost("${ip}/32", 0))
    ])
    error_message = "Каждый элемент списка должен быть корректным IPv4-адресом без маски."
  }
}

variable "text" {
  description = "любая строка"
  type        = string
  default     = "привет"

  validation {
    condition     = var.text == null ? false : var.text == lower(var.text)
    error_message = "Строка не должна содержать буквы верхнего регистра."
  }
}

variable "in_the_end_there_can_be_only_one" {
  description = "Who is better Connor or Duncan?"
  type = object({
    Dunkan = optional(bool)
    Connor = optional(bool)
  })
  default = { Dunkan = true, Connor = false }

  validation {
    condition = var.in_the_end_there_can_be_only_one == null ? false : (
      var.in_the_end_there_can_be_only_one.Dunkan != null &&
      var.in_the_end_there_can_be_only_one.Connor != null &&
      var.in_the_end_there_can_be_only_one.Dunkan != var.in_the_end_there_can_be_only_one.Connor
    )
    error_message = "There can be only one MacLeod"
  }
}

output "values" {
  value = {
    ip   = var.ip
    ips  = var.ips
    text = var.text
    pair = var.in_the_end_there_can_be_only_one
  }
}
