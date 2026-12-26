# Bootstrap: what the pipeline needs before it can run.
# Applied once, locally, by an admin (the pipeline can't create its own identity).
#   - resource group
#   - storage account for Terraform state
#   - two GitHub identities via OIDC (no secrets):
#       plan   -> read-only on the resource group, can write the state file
#       deploy -> can change resources, trusted ONLY from the approved azure-dev environment

terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
    azuread = { source = "hashicorp/azuread", version = "~> 3.0" }
  }
  backend "azurerm" {
    resource_group_name  = "rg-security-demo"
    storage_account_name = "sttfstate37fecb"
    container_name       = "tfstate"
    key                  = "0-bootstrap.tfstate"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {
    storage {
      # Manage storage accounts through Azure Resource Manager only. Don't call the
      # blob endpoint directly (it's closed by the firewall / needs extra data rights).
      data_plane_available = false
    }
  }
  subscription_id                 = "37fecbb4-1d58-468a-bf8c-1a87bbecc473"
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}

provider "azuread" {}

locals {
  # GitHub's immutable OIDC subject: owner and repo by name AND numeric ID.
  # Safer than names alone: if the repo is renamed or deleted and someone re-creates
  # "f-damoni/security", their tokens won't match. (gh api repos/f-damoni/security/actions/oidc/customization/sub)
  repo     = "f-damoni@313397671/security@1513068270"
  location = "northeurope"
  tags     = { env = "dev", cost-center = "devops", managed-by = "terraform" }
  issuer   = "https://token.actions.githubusercontent.com"
  audience = ["api://AzureADTokenExchange"]
}

data "azurerm_client_config" "me" {}
data "azuread_client_config" "me" {}

# ---------- resource group ----------
resource "azurerm_resource_group" "rg" {
  name     = "rg-security-demo"
  location = "westeurope"   # metadata only; resources go to northeurope
  tags     = local.tags
}

# ---------- Terraform state storage ----------
# Accepted:
#   AZU-0012 GitHub-hosted runners have changing IPs, so the network can't be closed;
#            access still needs Entra ID login + RBAC (shared keys are disabled)
#   AZU-0057 COST dev: logging billed per GB in Log Analytics
#   AZU-0058 COST dev: LRS; versioning + soft-delete protect the state instead
#   AZU-0060 COST dev: customer-managed keys need a Key Vault; Microsoft-managed keys are used
#   AZU-0061 existing account; turning it on means recreating the account
#trivy:ignore:AZU-0060
#trivy:ignore:AZU-0012
#trivy:ignore:AZU-0057
#trivy:ignore:AZU-0058
#trivy:ignore:AZU-0061
resource "azurerm_storage_account" "state" {
  name                            = "sttfstate37fecb"
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = local.location
  account_kind                    = "StorageV2"
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false   # Entra ID only
  default_to_oauth_authentication = true
  tags                            = merge(local.tags, { purpose = "terraform-state" })

  blob_properties {
    versioning_enabled = true                       # every state version is kept
    delete_retention_policy { days = 30 }           # deleted state can be recovered
    container_delete_retention_policy { days = 30 }
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"
}

# The pipeline identities can't remove this lock (needs Owner), so they can't delete the state.
resource "azurerm_management_lock" "state" {
  name       = "do-not-delete-terraform-state"
  scope      = azurerm_storage_account.state.id
  lock_level = "CanNotDelete"
  notes      = "Terraform state for the GitHub pipeline"
}

# The admin running bootstrap needs data access to the state too.
resource "azurerm_role_assignment" "admin_state" {
  scope                = azurerm_storage_account.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.me.object_id
}

# ---------- GitHub identities (OIDC) ----------
locals {
  identities = {
    plan = {
      # pull requests and main may run plan
      subjects = {
        pull-request = "repo:${local.repo}:pull_request"
        main         = "repo:${local.repo}:ref:refs/heads/main"
      }
      rg_roles = ["Reader"]
    }
    deploy = {
      # only jobs in the azure-dev environment, which needs manual approval
      subjects = {
        env-azure-dev = "repo:${local.repo}:environment:azure-dev"
      }
      rg_roles = ["Contributor"]
    }
  }
  federated = merge([
    for id, cfg in local.identities : {
      for name, subject in cfg.subjects : "${id}-${name}" => { id = id, name = name, subject = subject }
    }
  ]...)
  rg_roles = merge([
    for id, cfg in local.identities : { for r in cfg.rg_roles : "${id}-${r}" => { id = id, role = r } }
  ]...)
}

resource "azuread_application" "gh" {
  for_each     = local.identities
  display_name = "github-security-demo-${each.key}"
  owners       = [data.azuread_client_config.me.object_id]
}

resource "azuread_service_principal" "gh" {
  for_each  = local.identities
  client_id = azuread_application.gh[each.key].client_id
  owners    = [data.azuread_client_config.me.object_id]
}

resource "azuread_application_federated_identity_credential" "gh" {
  for_each       = local.federated
  application_id = azuread_application.gh[each.value.id].id
  display_name   = each.value.name
  issuer         = local.issuer
  subject        = each.value.subject
  audiences      = local.audience
}

resource "azurerm_role_assignment" "gh_rg" {
  for_each             = local.rg_roles
  scope                = azurerm_resource_group.rg.id
  role_definition_name = each.value.role
  principal_id         = azuread_service_principal.gh[each.value.id].object_id
  principal_type       = "ServicePrincipal"
}

# Both identities read/write the state file (plan takes a lock), nothing else.
resource "azurerm_role_assignment" "gh_state" {
  for_each             = local.identities
  scope                = azurerm_storage_container.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.gh[each.key].object_id
  principal_type       = "ServicePrincipal"
}

output "plan_client_id" { value = azuread_application.gh["plan"].client_id }
output "deploy_client_id" { value = azuread_application.gh["deploy"].client_id }
