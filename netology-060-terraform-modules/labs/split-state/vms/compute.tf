data "terraform_remote_state" "vpc" {
  backend = "local"
  config = {
    path = "${path.module}/../vpc/terraform.tfstate"
  }
}

locals {
  network_id            = data.terraform_remote_state.vpc.outputs.network_id
  subnets               = data.terraform_remote_state.vpc.outputs.subnets
  ssh_security_group_id = data.terraform_remote_state.vpc.outputs.ssh_security_group_id
}

locals {
  cloud_init = templatefile("${path.module}/../../../terraform/cloud-init.yml", {
    ssh_authorized_keys = jsonencode([var.ssh_public_key])
  })
  vm_labels = {
    marketing = { project = "marketing" }
    analytics = { project = "analytics" }
  }
}

module "marketing_vm" {
  source = "git::https://github.com/udjin10/yandex_compute_instance.git?ref=0f41ce711a18cd1a0cb037f21ab3c4acc9257c88"

  env_name               = var.lab_name
  instance_name          = "marketing"
  network_id             = local.network_id
  subnet_zones           = [var.vm_zone]
  subnet_ids             = [local.subnets[var.vm_zone].id]
  security_group_ids     = [local.ssh_security_group_id]
  image_family           = var.vm.image_family
  boot_disk_size         = var.vm.boot_disk_gb
  instance_cores         = var.vm.cores
  instance_memory        = var.vm.memory_gb
  instance_core_fraction = var.vm.core_fraction
  preemptible            = true
  public_ip              = true
  labels                 = local.vm_labels.marketing

  metadata = {
    user-data          = local.cloud_init
    serial-port-enable = "1"
    enable-oslogin     = "false"
  }
}

module "analytics_vm" {
  source = "git::https://github.com/udjin10/yandex_compute_instance.git?ref=0f41ce711a18cd1a0cb037f21ab3c4acc9257c88"

  env_name               = var.lab_name
  instance_name          = "analytics"
  network_id             = local.network_id
  subnet_zones           = [var.vm_zone]
  subnet_ids             = [local.subnets[var.vm_zone].id]
  security_group_ids     = [local.ssh_security_group_id]
  image_family           = var.vm.image_family
  boot_disk_size         = var.vm.boot_disk_gb
  instance_cores         = var.vm.cores
  instance_memory        = var.vm.memory_gb
  instance_core_fraction = var.vm.core_fraction
  preemptible            = true
  public_ip              = true
  labels                 = local.vm_labels.analytics

  metadata = {
    user-data          = local.cloud_init
    serial-port-enable = "1"
    enable-oslogin     = "false"
  }
}
