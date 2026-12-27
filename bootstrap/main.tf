# Bootstrap: what the pipeline needs before it can run.
# Applied once, locally, by an admin (the pipeline can't create its own identity).
#   - resource group
#   - storage account for Terraform state
#   - resource groups: dev (rg-security-demo, also holds the state) and prod (rg-security-prod)
#   - three GitHub identities via OIDC (no secrets):
#       plan        -> read-only on dev AND prod, can write the state file
#       deploy-dev  -> can change dev only,  trusted ONLY from the azure-dev environment
#       deploy-prod -> can change prod only, trusted ONLY from the azure-prod environment
#
# Files: resource groups + state storage (this file), GitHub identities
# (identities.tf), values (locals.tf), outputs (outputs.tf), imports.tf, moved.tf.

# ---------- resource groups ----------
# Dev (the original group; also holds the Terraform state).
resource "azurerm_resource_group" "rg" {
  name     = "rg-security-demo"
  location = "westeurope" # metadata only; resources go to northeurope
  tags     = local.tags
}

# Prod: its own resource group, so the dev identity has no rights on it.
resource "azurerm_resource_group" "prod" {
  name     = "rg-security-prod"
  location = local.location
  tags     = merge(local.tags, { env = "prod" })
}

locals {
  # Which resource group each environment uses (for the role assignments below).
  rg_ids = {
    dev  = azurerm_resource_group.rg.id
    prod = azurerm_resource_group.prod.id
  }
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
  shared_access_key_enabled       = false # Entra ID only
  default_to_oauth_authentication = true
  tags                            = merge(local.tags, { purpose = "terraform-state" })

  blob_properties {
    versioning_enabled = true             # every state version is kept
    delete_retention_policy { days = 30 } # deleted state can be recovered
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
