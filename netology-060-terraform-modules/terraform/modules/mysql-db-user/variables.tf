variable "cluster_id" {
  type = string
}

variable "database_name" {
  type = string
}

variable "username" {
  type = string
}

variable "password" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "password_version" {
  description = "Bump to rotate the DB password."
  type        = number
  default     = 1
}
