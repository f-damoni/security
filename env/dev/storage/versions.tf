# Terraform and provider versions, and where the state is kept.

terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
  }

  # Where Terraform keeps its "state" (its record of what it created).
  # Stored in Azure Storage, accessed with Entra ID login - no storage keys.
  backend "azurerm" {
    resource_group_name  = "rg-security-demo"
    storage_account_name = "sttfstate37fecb"
    container_name       = "tfstate"
    key                  = "1-storage.tfstate" # original name kept, so the existing dev state is reused
    use_azuread_auth     = true
  }
}
