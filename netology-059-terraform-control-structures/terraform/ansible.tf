locals {
  inventory_groups = {
    webservers = yandex_compute_instance.web
    databases  = values(yandex_compute_instance.db)
    storage    = [yandex_compute_instance.storage]
  }
  bastion_public_ip = var.nat ? null : yandex_compute_instance.bastion[0].network_interface[0].nat_ip_address
}

resource "local_file" "inventory" {
  filename             = "${path.module}/.lab/hosts.ini"
  file_permission      = "0600"
  directory_permission = "0700"
  content = templatefile("${path.module}/hosts.tftpl", {
    groups            = local.inventory_groups
    ssh_user          = var.ssh_user
    bastion_public_ip = local.bastion_public_ip
  })
}

resource "null_resource" "ansible" {
  count = var.run_ansible ? 1 : 0

  triggers = {
    inventory = local_file.inventory.content_sha256
    vms       = sha256(jsonencode(concat(yandex_compute_instance.web[*].id, values(yandex_compute_instance.db)[*].id, [yandex_compute_instance.storage.id], yandex_compute_instance.bastion[*].id)))
    playbook  = filesha256("${path.module}/check.yml")
    ssh       = filesha256("${path.module}/ssh.cfg")
    ssh_key   = sha256(local.ssh_public_key)
  }

  provisioner "local-exec" {
    working_dir = path.module
    command     = "ansible-playbook -i .lab/hosts.ini check.yml"
    environment = {
      ANSIBLE_SSH_ARGS = "-F ssh.cfg"
    }
  }
}
