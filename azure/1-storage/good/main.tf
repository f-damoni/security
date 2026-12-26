# =============================================================================
# GOOD EXAMPLE - the secure, low-cost version of ../bad/main.tf.
# This is the code the pipeline deploys to Azure (plan on PR, apply after approval).
# =============================================================================

terraform {
  # Which provider (plugin) talks to Azure, and which versions are allowed.
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
  }

  # Where Terraform keeps its "state" (its record of what it created).
  # Stored in Azure Storage, accessed with Entra ID login - no storage keys.
  backend "azurerm" {
    resource_group_name  = "rg-security-demo"
    storage_account_name = "sttfstate37fecb"
    container_name       = "tfstate"
    key                  = "1-storage.tfstate"   # file name of this project's state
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
  storage_use_azuread             = true    # talk to storage with Entra ID, not keys
  resource_provider_registrations = "none"  # don't change subscription-wide settings
  # Login (tenant, subscription, identity) comes from ARM_* variables in the pipeline.
}

# Use the existing resource group (created by ../../0-bootstrap).
# "data" = read only: this code can't create or delete the group.
data "azurerm_resource_group" "rg" {
  name = "rg-security-demo"
}

# Findings we accept on purpose, to save cost in dev. Turn them on in prod.
#   AZU-0057 logging is billed per GB in Log Analytics
#   AZU-0058 LRS on purpose, geo-replication roughly doubles storage price
#trivy:ignore:AZU-0057
#trivy:ignore:AZU-0058
resource "azurerm_storage_account" "sa" {
  name                = "stsecdemo37fecb"   # must be unique in all of Azure, lowercase, max 24
  resource_group_name = data.azurerm_resource_group.rg.name
  location            = "northeurope"       # westeurope refused new resources on this subscription

  # --- cost ---
  account_tier             = "Standard"  # cheapest tier
  account_replication_type = "LRS"       # 3 copies in one datacenter; cheapest, fine for dev

  # --- encryption in transit ---
  https_traffic_only_enabled = true      # fixes: HTTP allowed
  min_tls_version            = "TLS1_2"  # fixes: old TLS version

  # --- who can get in ---
  allow_nested_items_to_be_public = false  # fixes: anonymous blob access
  public_network_access_enabled   = false  # fixes: open to the internet
  shared_access_key_enabled       = false  # no account keys; Entra ID login + RBAC only

  # --- encryption at rest ---
  infrastructure_encryption_enabled = true # second layer of encryption, no extra cost

  # --- tags: who owns it, who pays (for cost reports), and what it's for ---
  tags = { env = "dev", cost-center = "devops", purpose = "security-demo" }

  # --- soft-delete: deleted blobs and containers can be restored for 7 days ---
  blob_properties {
    delete_retention_policy { days = 7 }
    container_delete_retention_policy { days = 7 }
  }

  # --- firewall: block everything by default ---
  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]   # trusted Azure services (e.g. backup) still work
  }
}
