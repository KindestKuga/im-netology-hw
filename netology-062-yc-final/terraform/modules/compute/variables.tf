variable "name" {
  type = string
}

variable "zone" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "service_account_id" {
  type    = string
  default = null
}

variable "public_ipv4" {
  type    = bool
  default = true
}

variable "internal_ip" {
  type    = string
  default = null
}

variable "install_docker" {
  type    = bool
  default = true
}

variable "ssh_public_key" {
  description = "One OpenSSH public key for the lab user, not a private key."
  type        = string

  validation {
    condition = can(regex(
      "^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521)) [A-Za-z0-9+/]+={0,2}( [^\r\n]*)?$",
      trimspace(var.ssh_public_key)
    ))
    error_message = "Provide one OpenSSH public key (the contents of a .pub file)."
  }
}

variable "vm" {
  type = object({
    platform_id   = optional(string, "standard-v3")
    image_family  = string
    cores         = number
    memory_gb     = number
    core_fraction = number
    disk_gb       = number
    preemptible   = bool
  })
}
