mock_provider "yandex" {
  mock_resource "yandex_mdb_mysql_cluster" {
    defaults = { id = "c9qvh0egfecmock000001" }
  }
}

run "private_managers_behind_nlb" {
  command = apply

  variables {
    folder_id       = "b1gvh0egfecmock000001"
    ssh_cidr        = "192.0.2.20/32"
    ssh_public_key  = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJ fixture"
    db_password     = "SyntheticMockFixture0123456789ABC"
    schema_password = "SyntheticSchemaFixture0123456789AB"
    lockbox = {
      profile    = "cluster"
      secret_id  = "e6qvh0egfecmock000002"
      version_id = "e6qvh0egfecmock000003"
    }
  }

  override_resource {
    target = yandex_vpc_address.ingress
    values = { external_ipv4_address = { address = "192.0.2.41" } }
  }

  override_resource {
    target = module.bastion.yandex_vpc_address.public_ipv4[0]
    values = { external_ipv4_address = { address = "192.0.2.42" } }
  }

  assert {
    condition = output.public_ip == "192.0.2.41" && output.bastion_ip == "192.0.2.42" && (
      yandex_vpc_address.ingress.name == "${var.name}-nlb-ip-${var.nlb_ip_zone}" &&
      one(yandex_vpc_address.ingress.external_ipv4_address).zone_id == var.nlb_ip_zone &&
      alltrue([for manager in module.manager : manager.public_ip == null])
    )
    error_message = "Only the NLB and the bastion may have public IPs."
  }

  assert {
    condition = output.manager_ips == {
      manager-1 = "10.71.10.10"
      manager-2 = "10.71.11.10"
      manager-3 = "10.71.12.10"
      } && toset([for subnet in yandex_vpc_subnet.manager : subnet.zone]) == toset(["ru-central1-a", "ru-central1-d", "ru-central1-e"]) && alltrue([
        for subnet in yandex_vpc_subnet.manager : subnet.route_table_id == yandex_vpc_route_table.managers.id
    ])
    error_message = "Three stable private manager addresses must be in different zones with NAT egress."
  }

  assert {
    condition = toset([for target in yandex_lb_target_group.managers.target : { address = target.address, subnet_id = target.subnet_id }]) == toset([
      for key, ip in output.manager_ips : { address = ip, subnet_id = yandex_vpc_subnet.manager[key].id }
      ]) && toset([for listener in yandex_lb_network_load_balancer.ingress.listener : listener.port if listener.protocol == "tcp" && listener.target_port == listener.port]) == toset([80, 443]) && (
      one(one(one(yandex_lb_network_load_balancer.ingress.attached_target_group).healthcheck).http_options).path == "/readyz" &&
      one(one(one(yandex_lb_network_load_balancer.ingress.attached_target_group).healthcheck).http_options).port == 80
    )
    error_message = "The NLB must target the managers on TCP 80/443 and check HTTP /readyz on port 80."
  }

  assert {
    condition = alltrue([
      for check in one(yandex_lb_network_load_balancer.ingress.attached_target_group).healthcheck :
      check.timeout == 5 && check.interval == 10 && check.healthy_threshold == 2 && check.unhealthy_threshold == 2
    ])
    error_message = "Readiness probes must allow five seconds, run every ten seconds, and require two consecutive results."
  }

  assert {
    condition = one(yandex_vpc_security_group.bastion.ingress).port == 22 && toset(one(yandex_vpc_security_group.bastion.ingress).v4_cidr_blocks) == toset([var.ssh_cidr]) && (
      toset([for rule in yandex_vpc_security_group.manager.ingress : "${rule.protocol}/${rule.port}" if rule.predefined_target == "self_security_group"]) == toset(["TCP/2377", "TCP/7946", "UDP/7946", "UDP/4789"]) &&
      alltrue([for rule in yandex_vpc_security_group.manager.ingress : rule.predefined_target == "self_security_group" if contains([2377, 7946, 4789], rule.port)]) &&
      anytrue([for rule in yandex_vpc_security_group.manager.ingress : rule.port == 80 && rule.predefined_target == "loadbalancer_healthchecks"])
    )
    error_message = "Bastion ingress must be operator SSH only; Swarm must stay on the manager SG and NLB probes must pass."
  }

  assert {
    condition = tomap({ for key, subnet in yandex_vpc_subnet.db : key => subnet.zone }) == var.mysql_zones && (
      output.db_host == "c-${output.mysql_cluster_id}.rw.mdb.yandexcloud.net"
    )
    error_message = "MySQL subnets must follow the keyed zone placements and the DB output must be the primary RW FQDN."
  }

  assert {
    condition     = output.lockbox_version_id == var.lockbox.version_id
    error_message = "The cluster records the exact Lockbox version applied to the runtime MySQL user."
  }
}