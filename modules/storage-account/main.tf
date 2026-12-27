# =============================================================================
# Reusable module: a secure, low-cost Azure Storage Account.
#
# Every setting that matters for security is fixed here, so each project that
# uses this module gets the same protection without copying code:
#   - HTTPS only, TLS 1.2+
#   - no public network access, firewall denies by default
#   - no anonymous blob access, no account keys (Entra ID login only)
#   - double encryption at rest, soft-delete for 7 days
#
# Usage (from any Terraform folder):
#   module "storage" {
#     source              = "../../modules/storage-account"
#     name                = "stmyapp001"
#     resource_group_name = "rg-security-demo"
#     tags                = { env = "dev", cost-center = "devops" }
#   }
# =============================================================================

terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
  }
}

# ---- Inputs: only what differs between projects -----------------------------
variable "name" {
  description = "Storage account name: globally unique, 3-24 lowercase letters and digits."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Use 3-24 lowercase letters and digits only."
  }
}

variable "resource_group_name" {
  description = "Existing resource group to create the account in."
  type        = string
}

variable "location" {
  description = "Azure region. westeurope refuses new resources on this subscription."
  type        = string
  default     = "northeurope"
}

variable "tags" {
  description = "Tags for cost reports. env and cost-center are required."
  type        = map(string)
  validation {
    condition     = contains(keys(var.tags), "env") && contains(keys(var.tags), "cost-center")
    error_message = "Tags must include env and cost-center."
  }
}

variable "soft_delete_days" {
  description = "How many days deleted blobs and containers can be restored."
  type        = number
  default     = 7
}

# ---- The storage account -----------------------------------------------------
# Findings accepted for dev to save cost (turn them on in prod):
#   AZU-0057 logging is billed per GB in Log Analytics
#   AZU-0058 LRS on purpose, geo-replication roughly doubles storage price
#trivy:ignore:AZU-0057
#trivy:ignore:AZU-0058
resource "azurerm_storage_account" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  # --- cost ---
  account_tier             = "Standard" # cheapest tier
  account_replication_type = "LRS"      # 3 copies in one datacenter; cheapest

  # --- encryption in transit ---
  https_traffic_only_enabled = true
  min_tls_version            = "TLS1_2"

  # --- who can get in ---
  allow_nested_items_to_be_public = false # no anonymous blob access
  public_network_access_enabled   = false # not reachable from the internet
  shared_access_key_enabled       = false # no account keys; Entra ID login + RBAC only

  # --- encryption at rest ---
  infrastructure_encryption_enabled = true # second layer of encryption, no extra cost

  tags = var.tags

  # --- soft-delete: deleted blobs and containers can be restored ---
  blob_properties {
    delete_retention_policy { days = var.soft_delete_days }
    container_delete_retention_policy { days = var.soft_delete_days }
  }

  # --- firewall: block everything by default ---
  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"] # trusted Azure services (e.g. backup) still work
  }
}

# ---- Outputs: what other code may need --------------------------------------
output "id" {
  description = "Resource ID of the storage account."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Name of the storage account."
  value       = azurerm_storage_account.this.name
}
