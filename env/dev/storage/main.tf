# =============================================================================
# DEV - storage. Deployed by deploy-dev-storage.yml (after your approval).
# Calls the shared module in ../../../modules, which holds the secure, low-cost settings.
# =============================================================================

module "storage" {
  source              = "../../../modules/storage-account"
  name                = "stsecdemo37fecb" # must be unique in all of Azure
  resource_group_name = local.resource_group_name
  tags                = local.tags
}
