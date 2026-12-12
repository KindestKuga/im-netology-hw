mock_provider "yandex" {
  mock_resource "yandex_iam_service_account" {
    defaults = { id = "ajevh0egfecmock000001" }
  }

  mock_resource "yandex_lockbox_secret" {
    defaults = { id = "e6qvh0egfecmock000001" }
  }

  mock_resource "yandex_lockbox_secret_version" {
    defaults = { id = "e6qvh0egfecmock000002" }
  }
}

run "private_versioned_state_and_generated_password" {
  command = apply

  variables {
    folder_id   = "b1gvh0egfecmock000001"
    bucket_name = "netology-final-test-state"
    name        = "netology-test-standalone"
  }

  assert {
    condition = try(
      !one(yandex_storage_bucket.state.anonymous_access_flags).read &&
      !one(yandex_storage_bucket.state.anonymous_access_flags).list &&
      !one(yandex_storage_bucket.state.anonymous_access_flags).config_read &&
      !yandex_storage_bucket.state.force_destroy && one(yandex_storage_bucket.state.versioning).enabled,
      false
    )
    error_message = "State must be private, versioned, and never emptied by Terraform."
  }

  assert {
    condition = yandex_storage_bucket_iam_binding.state.bucket == output.bucket_name && (
      yandex_storage_bucket_iam_binding.state.role == "storage.editor" &&
      yandex_storage_bucket_iam_binding.state.members == toset(["serviceAccount:${yandex_iam_service_account.state.id}"]) &&
      yandex_iam_service_account.state.name == "${var.name}-state" &&
      yandex_iam_service_account_static_access_key.state.service_account_id == yandex_iam_service_account.state.id
    )
    error_message = "The backend account must get storage.editor on its own bucket only."
  }

  assert {
    condition = try(
      output.db_secret_id == yandex_lockbox_secret.db.id &&
      yandex_lockbox_secret.db.name == "${var.name}-db" &&
      one(yandex_lockbox_secret.db.password_payload_specification).password_key == "password" &&
      one(yandex_lockbox_secret.db.password_payload_specification).length == 32 &&
      !one(yandex_lockbox_secret.db.password_payload_specification).include_punctuation,
      false
    )
    error_message = "Lockbox must generate the initial 32-character alphanumeric password."
  }

  assert {
    condition = (
      yandex_lockbox_secret_version.db.secret_id == yandex_lockbox_secret.db.id &&
      length(yandex_lockbox_secret_version.db.entries) == 0 &&
      output.db_secret_version_id == yandex_lockbox_secret_version.db.id
    )
    error_message = "Create a generated version without inline entries and export its exact ID."
  }
}
