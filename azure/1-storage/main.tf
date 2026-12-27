# =============================================================================
# Project: one storage account for the security demo.
# Deployed by the pipeline (plan on PR, apply after approval).
# All security settings come from the reusable module ../../modules/storage-account.
# =============================================================================

terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
  }

  # Where Terraform keeps its "state" (its record of what it created).
  # Stored in Azure Storage, accessed with Entra ID login - no storage keys.
  # Each Terraform folder needs its own "key" (file name), or they overwrite each other.
  backend "azurerm" {
    resource_group_name  = "rg-security-demo"
    storage_account_name = "sttfstate37fecb"
    container_name       = "tfstate"
    key                  = "1-storage.tfstate"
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
  storage_use_azuread             = true   # talk to storage with Entra ID, not keys
  resource_provider_registrations = "none" # don't change subscription-wide settings
  # Login (tenant, subscription, identity) comes from ARM_* variables in the pipeline.
}

# The storage account, with all security settings from the shared module.
module "storage" {
  source              = "../../modules/storage-account"
  name                = "stsecdemo37fecb" # must be unique in all of Azure
  resource_group_name = "rg-security-demo"
  tags                = { env = "dev", cost-center = "devops", purpose = "security-demo" }
}

# The account already exists under its old address (before the module).
# "moved" tells Terraform it's the same account, so it is NOT deleted and re-created.
moved {
  from = azurerm_storage_account.sa
  to   = module.storage.azurerm_storage_account.this
}
