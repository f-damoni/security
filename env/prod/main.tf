# =============================================================================
# PROD environment. Deployed by deploy-prod.yml (after your approval).
# Calls the shared modules in ../../modules, which hold the secure, low-cost settings.
# Add more module blocks here as the environment grows.
# =============================================================================

module "storage" {
  source              = "../../modules/storage-account"
  name                = "stsecprod37fecb" # must be unique in all of Azure
  resource_group_name = local.resource_group_name
  tags                = local.tags
}
