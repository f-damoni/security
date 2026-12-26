resource "azurerm_resource_group" "rg" {
  name     = "rg-demo"
  location = "westeurope"
}

resource "azurerm_storage_account" "sa" {
  name                            = "stdemobad001"
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  account_tier                    = "Premium"   # COST: premium for a dev bucket
  account_replication_type        = "GZRS"      # COST: geo-zone replication for dev data
  https_traffic_only_enabled      = false       # SEC: plain HTTP allowed
  min_tls_version                 = "TLS1_0"    # SEC: old TLS
  allow_nested_items_to_be_public = true        # SEC: anonymous blob access
  public_network_access_enabled   = true        # SEC: open to the internet
}
