resource "azurerm_resource_group" "rg" {
  name     = "rg-demo"
  location = "westeurope"
  tags     = { env = "dev", cost-center = "devops" }
}

resource "azurerm_storage_account" "sa" {
  #checkov:skip=CKV2_AZURE_33:COST dev - private endpoint billed per hour; public access already disabled
  #checkov:skip=CKV2_AZURE_1:COST dev - Microsoft-managed keys are enough for non-critical data
  #checkov:skip=CKV_AZURE_206:COST dev - LRS on purpose, GRS roughly doubles storage price
  #checkov:skip=CKV_AZURE_33:No queues used in this account
  name                            = "stdemogood001"
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  account_tier                    = "Standard"  # cheapest tier
  account_replication_type        = "LRS"       # cheapest replication, fine for dev
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = false
  shared_access_key_enabled       = false       # use Entra ID instead of account keys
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
