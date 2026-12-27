# How Terraform talks to Azure (azurerm) and Entra ID (azuread).
# Runs locally with the admin's Azure CLI login.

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
