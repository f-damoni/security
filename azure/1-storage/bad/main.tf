# =============================================================================
# BAD EXAMPLE - intentionally insecure. Never deployed; only scanned so you can
# see what the scanner catches. Compare with ../good/main.tf for the fixes.
# =============================================================================

resource "azurerm_resource_group" "rg" {
  name     = "rg-demo"
  location = "westeurope"
}

resource "azurerm_storage_account" "sa" {
  name                            = "stdemobad001"
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  account_tier                    = "Premium"   # COST: premium tier for dev data
  account_replication_type        = "GZRS"      # COST: geo-zone replication for dev data
  https_traffic_only_enabled      = false       # SECURITY: plain HTTP allowed
  min_tls_version                 = "TLS1_0"    # SECURITY: old, broken TLS version
  allow_nested_items_to_be_public = true        # SECURITY: anyone can read blobs anonymously
  public_network_access_enabled   = true        # SECURITY: reachable from the whole internet
  # SECURITY: no network rules, no soft-delete, account keys allowed (default)
}
