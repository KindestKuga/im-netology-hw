terraform {
  required_version = ">= 1.12.0, < 1.16.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "= 5.14.0"
    }
  }
}

provider "vault" {
  address = "http://127.0.0.1:8200"
}

data "vault_generic_secret" "example" {
  path = "secret/example"
}

resource "vault_kv_secret_v2" "terraform_example" {
  mount                = "secret"
  name                 = "terraform-example"
  data_json_wo         = jsonencode({ test = "created-by-terraform" })
  data_json_wo_version = 1
  delete_all_versions  = true
}

output "vault_example" {
  value     = data.vault_generic_secret.example.data["test"]
  sensitive = true
}
