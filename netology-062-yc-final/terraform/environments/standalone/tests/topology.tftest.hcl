mock_provider "yandex" {
  override_during = plan

  mock_resource "yandex_iam_service_account" {
    defaults = { id = "ajevh0egfecmock000001" }
  }

  mock_resource "yandex_cloudregistry_registry" {
    defaults = { id = "cr0vh0egfecmock000001" }
  }
}

run "subnets_and_ingress" {
  command = apply

  module {
    source = "../../modules/network"
  }

  variables {
    name     = "test-capstone"
    web_zone = "ru-central1-d"
    db_zone  = "ru-central1-a"
    web_cidr = "10.90.1.0/24"
    db_cidr  = "10.90.2.0/24"
    ssh_cidr = "192.0.2.20/32"
  }

  assert {
    condition = toset(keys(yandex_vpc_subnet.workload)) == toset(["web", "db"]) && (
      yandex_vpc_subnet.workload["web"].zone == var.web_zone &&
      yandex_vpc_subnet.workload["db"].zone == var.db_zone &&
      alltrue([for key, subnet in yandex_vpc_subnet.workload :
        subnet.network_id == output.network_id && subnet.name == "${var.name}-${key}-${subnet.zone}"
      ])
    )
    error_message = "Web and DB subnets must use independent zones and show them in their cloud names."
  }

  assert {
    condition = length(yandex_vpc_security_group.web.ingress) == 3 && toset([
      for rule in yandex_vpc_security_group.web.ingress : rule.port
      ]) == toset([22, 80, 443]) && alltrue([
      for rule in yandex_vpc_security_group.web.ingress : rule.protocol == "TCP" && toset(rule.v4_cidr_blocks) == toset([
        rule.port == 22 ? "192.0.2.20/32" : "0.0.0.0/0"
      ])
    ])
    error_message = "Web may expose only TCP 22/80/443; SSH must match the operator IPv4 /32."
  }
}

run "reject_public_ssh" {
  command = plan

  module {
    source = "../../modules/network"
  }

  variables {
    name     = "test-capstone"
    web_zone = "ru-central1-a"
    db_zone  = "ru-central1-a"
    web_cidr = "10.90.1.0/24"
    db_cidr  = "10.90.2.0/24"
    ssh_cidr = "0.0.0.0/0"
  }

  expect_failures = [var.ssh_cidr]
}

run "startup_and_static_ip" {
  command = apply

  module {
    source = "../../modules/compute"
  }

  variables {
    name               = "test-capstone-web-ru-central1-d"
    zone               = "ru-central1-d"
    subnet_id          = "e9bvh0egfecmock000001"
    security_group_id  = "enpvh0egfecmock000001"
    service_account_id = "ajevh0egfecmock000001"
    ssh_public_key     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJ fixture"
    vm = {
      platform_id   = "standard-v2"
      image_family  = "ubuntu-2404-lts"
      cores         = 2
      memory_gb     = 2
      core_fraction = 20
      disk_gb       = 20
      preemptible   = false
    }
  }

  override_resource {
    target = yandex_vpc_address.public_ipv4[0]
    values = { external_ipv4_address = { address = "192.0.2.42" } }
  }

  assert {
    condition     = one(one(yandex_compute_instance.node.boot_disk).initialize_params).name == "${var.name}-boot"
    error_message = "The boot disk must have a readable name derived from its VM name."
  }

  assert {
    condition = try(
      output.public_ip == "192.0.2.42" &&
      one(yandex_compute_instance.node.network_interface).nat &&
      one(yandex_compute_instance.node.network_interface).nat_ip_address == output.public_ip &&
      one(yandex_compute_instance.node.network_interface).subnet_id == var.subnet_id &&
      one(yandex_compute_instance.node.network_interface).security_group_ids == toset([var.security_group_id]) &&
      yandex_compute_instance.node.service_account_id == var.service_account_id &&
      yandex_compute_instance.node.platform_id == var.vm.platform_id &&
      yandex_compute_instance.node.zone == var.zone &&
      one(yandex_vpc_address.public_ipv4[0].external_ipv4_address).zone_id == var.zone &&
      yandex_vpc_address.public_ipv4[0].name == "${var.name}-ip",
      false
    )
    error_message = "The VM must use the selected platform and zone, its matching reserved IPv4 and web networking."
  }

  assert {
    condition = try(
      contains(yamldecode(yandex_compute_instance.node.metadata["user-data"]).packages, "docker.io") &&
      contains(yamldecode(yandex_compute_instance.node.metadata["user-data"]).packages, "docker-compose-v2") &&
      one(yamldecode(yandex_compute_instance.node.metadata["user-data"]).users[0].ssh_authorized_keys) == var.ssh_public_key &&
      strcontains(yandex_compute_instance.node.metadata["user-data"], "DOCKER-USER") &&
      yandex_compute_instance.node.metadata["enable-oslogin"] == "false",
      false
    )
    error_message = "Cloud-init must install Docker and Compose, set the lab key and block metadata from bridges."
  }

  assert {
    condition = try(
      trimspace(one([
        for f in yamldecode(yandex_compute_instance.node.metadata["user-data"]).write_files : f.content
        if f.path == "/etc/ssh/sshd_config.d/00-netology-062.conf"
      ])) == "PermitRootLogin no",
      false
    )
    error_message = "The VM must forbid direct SSH login as root."
  }
}

run "private_mysql" {
  command = apply

  module {
    source = "../../modules/mysql"
  }

  variables {
    name                = "test-capstone-mysql"
    network_id          = "enpvh0egfecmock000001"
    security_group_name = "test-capstone-db"
    client_sg_id        = "enpvh0egfecmock000002"
    hosts               = { mysql-1 = { zone = "ru-central1-a", subnet_id = "e9bvh0egfecmock000002" } }
    mysql = {
      version   = "8.0"
      preset    = "s2.micro"
      disk_type = "network-hdd"
      disk_gb   = 10
    }
    db_name            = "virtd"
    db_user            = "app"
    db_password        = "SyntheticMockFixture0123456789ABC"
    lockbox_version_id = "e6qvh0egfecmock000003"
    enable_schema_user = true
    schema_password    = "SyntheticSchemaFixture0123456789AB"
  }

  override_resource {
    target = yandex_mdb_mysql_cluster.application
    values = { host = { fqdn = "rc1a-fixture.mdb.yandexcloud.net" } }
  }

  assert {
    condition = try(
      output.db_host == "rc1a-fixture.mdb.yandexcloud.net" &&
      !one(yandex_mdb_mysql_cluster.application.host).assign_public_ip &&
      one(yandex_mdb_mysql_cluster.application.host).subnet_id == var.hosts["mysql-1"].subnet_id &&
      yandex_mdb_mysql_cluster.application.network_id == var.network_id &&
      yandex_mdb_mysql_cluster.application.security_group_ids == toset([yandex_vpc_security_group.db.id]),
      false
    )
    error_message = "Use one private MySQL host in the DB subnet and export its FQDN."
  }

  assert {
    condition = try(
      one(yandex_vpc_security_group.db.ingress).port == 3306 &&
      one(yandex_vpc_security_group.db.ingress).protocol == "TCP" &&
      one(yandex_vpc_security_group.db.ingress).security_group_id == var.client_sg_id &&
      one(yandex_vpc_security_group.db.ingress).v4_cidr_blocks == null &&
      one(yandex_vpc_security_group.db.ingress).v6_cidr_blocks == null,
      false
    )
    error_message = "MySQL must accept TCP 3306 only from the web security group."
  }
  assert {
    condition = try(
      yandex_mdb_mysql_cluster.application.backup_retain_period_days == 7 &&
      one(yandex_mdb_mysql_cluster.application.backup_window_start).hours == 3 &&
      one(yandex_mdb_mysql_cluster.application.backup_window_start).minutes == 0,
      false
    )
    error_message = "Daily MySQL backups start at 03:00 UTC and are retained for seven days."
  }

  assert {
    condition = try(
      one(yandex_mdb_mysql_user.app.permission).database_name == output.db_name &&
      toset(one(yandex_mdb_mysql_user.app.permission).roles) == toset(["SELECT", "INSERT"]) &&
      toset(one(yandex_mdb_mysql_user.schema[0].permission).roles) == toset(["CREATE"]),
      false
    )
    error_message = "The runtime user gets SELECT/INSERT only; the temporary schema user gets CREATE only."
  }

  assert {
    condition     = output.lockbox_version_id == var.lockbox_version_id && yandex_mdb_mysql_user.app.password_wo_version == 534891764
    error_message = "Record the exact version of the initial Lockbox password and derive its numeric marker."
  }
}

run "remove_schema_user" {
  command = plan

  module {
    source = "../../modules/mysql"
  }

  variables {
    name                = "test-capstone-mysql"
    network_id          = "enpvh0egfecmock000001"
    security_group_name = "test-capstone-db"
    client_sg_id        = "enpvh0egfecmock000002"
    hosts               = { mysql-1 = { zone = "ru-central1-a", subnet_id = "e9bvh0egfecmock000002" } }
    mysql = {
      version                   = "8.0"
      preset                    = "s2.micro"
      disk_type                 = "network-hdd"
      disk_gb                   = 10
      backup_retain_period_days = 14
      backup_window_start       = { hours = 4, minutes = 15 }
    }
    db_name            = "virtd"
    db_user            = "app"
    db_password        = "SyntheticRotatedFixture0123456789"
    lockbox_version_id = "e6qvh0egfecmock000006"
  }

  assert {
    condition = length(yandex_mdb_mysql_user.schema) == 0 && (
      output.cluster_id == run.private_mysql.cluster_id && output.db_user == run.private_mysql.db_user &&
      output.lockbox_version_id == var.lockbox_version_id && output.lockbox_version_id != run.private_mysql.lockbox_version_id &&
      yandex_mdb_mysql_user.app.password_wo_version == 186947089
    )
    error_message = "Drop schema_init without replacing the cluster; the changed Lockbox version must trigger a runtime password update even with a lower marker."
  }

  assert {
    condition = (
      yandex_mdb_mysql_cluster.application.backup_retain_period_days == 14 &&
      one(yandex_mdb_mysql_cluster.application.backup_window_start).hours == 4 &&
      one(yandex_mdb_mysql_cluster.application.backup_window_start).minutes == 15
    )
    error_message = "The backup retention and UTC start time must follow the mysql input."
  }
}

run "web_iam_is_resource_scoped" {
  command = plan

  module {
    source = "../../modules/registry"
  }

  variables {
    name              = "test-capstone"
    folder_id         = "b1gvh0egfecmock000001"
    lockbox_secret_id = "e6qvh0egfecmock000002"
  }

  assert {
    condition = yandex_cloudregistry_registry.docker.id == output.registry_id && (
      yandex_cloudregistry_registry.docker.folder_id == "b1gvh0egfecmock000001" &&
      yandex_cloudregistry_registry.docker.kind == "DOCKER" && yandex_cloudregistry_registry.docker.type == "LOCAL"
    )
    error_message = "Create a local Docker Cloud Registry in the dedicated lab folder."
  }

  assert {
    condition = yandex_cloudregistry_registry_iam_member.puller.registry_id == output.registry_id && (
      yandex_cloudregistry_registry_iam_member.puller.role == "cloud-registry.artifacts.puller" &&
      yandex_cloudregistry_registry_iam_member.puller.member == "serviceAccount:${output.service_account_id}"
      ) && (
      yandex_lockbox_secret_iam_member.runtime_payload_reader.secret_id == var.lockbox_secret_id &&
      yandex_lockbox_secret_iam_member.runtime_payload_reader.role == "lockbox.payloadViewer" &&
      yandex_lockbox_secret_iam_member.runtime_payload_reader.member == "serviceAccount:${output.service_account_id}" &&
      output.service_account_id == yandex_iam_service_account.runtime.id
    )
    error_message = "Only grant the VM account pull on this registry and payload read on this Lockbox secret."
  }
}
