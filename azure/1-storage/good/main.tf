resource "azurerm_resource_group" "rg" {
  name     = "rg-demo"
  location = "westeurope"
  tags     = { env = "dev", cost-center = "devops" }
}

# Accepted for dev to save cost (enable in prod):
#   AZU-0057 logging is billed per GB in Log Analytics
#   AZU-0058 LRS on purpose, geo-replication roughly doubles storage price
#trivy:ignore:AZU-0057
#trivy:ignore:AZU-0058
resource "azurerm_storage_account" "sa" {
  name                            = "stdemogood001"
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  account_tier                    = "Standard"  # cheapest tier
  account_replication_type        = "LRS"       # cheapest replication, fine for dev
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = true
  shared_access_key_enabled         = false     # use Entra ID instead of account keys
  infrastructure_encryption_enabled = true      # double encryption, no extra cost
  tags                            = { env = "dev", cost-center = "devops" }

  blob_properties {                             # soft-delete: recover deleted data for 7 days
    delete_retention_policy { days = 7 }
    container_delete_retention_policy { days = 7 }
  }

  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }
}
