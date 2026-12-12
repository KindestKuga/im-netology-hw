variable "name" {
  type = string
}

variable "folder_id" {
  description = "Dedicated lab folder for the Docker Cloud Registry."
  type        = string
}

variable "lockbox_secret_id" {
  type = string
}

resource "yandex_cloudregistry_registry" "docker" {
  name      = var.name
  folder_id = var.folder_id
  kind      = "DOCKER"
  type      = "LOCAL"
}

resource "yandex_iam_service_account" "runtime" {
  name = "${var.name}-web"
}

resource "yandex_cloudregistry_registry_iam_member" "puller" {
  registry_id = yandex_cloudregistry_registry.docker.id
  role        = "cloud-registry.artifacts.puller"
  member      = "serviceAccount:${yandex_iam_service_account.runtime.id}"
}

resource "yandex_lockbox_secret_iam_member" "runtime_payload_reader" {
  secret_id = var.lockbox_secret_id
  role      = "lockbox.payloadViewer"
  member    = "serviceAccount:${yandex_iam_service_account.runtime.id}"
}

output "registry_id" {
  value = yandex_cloudregistry_registry.docker.id
}

output "service_account_id" {
  value = yandex_iam_service_account.runtime.id
}
