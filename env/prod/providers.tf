# How Terraform talks to Azure.
# Login (tenant, subscription, identity) comes from ARM_* variables in the pipeline.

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
}
