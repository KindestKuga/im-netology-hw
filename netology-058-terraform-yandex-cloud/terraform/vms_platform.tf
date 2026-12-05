variable "vm_web_platform_id" {
  type    = string
  default = "standard-v2"
}

variable "vm_web_preemptible" {
  type    = bool
  default = true
}

variable "vm_db_platform_id" {
  type    = string
  default = "standard-v2"
}

variable "vm_db_preemptible" {
  type    = bool
  default = true
}

variable "vm_db_zone" {
  type    = string
  default = "ru-central1-b"
}

variable "vm_db_cidr" {
  type    = list(string)
  default = ["10.0.2.0/24"]
}

variable "vm_project" {
  type    = string
  default = "netology"
}

variable "vm_environment" {
  type    = string
  default = "develop"
}

variable "vm_purpose" {
  type    = string
  default = "platform"
}

variable "vm_web_role" {
  type    = string
  default = "web"
}

variable "vm_db_role" {
  type    = string
  default = "db"
}

# }
