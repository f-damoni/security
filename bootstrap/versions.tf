# Terraform and provider versions, and where the bootstrap's own state is kept.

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
