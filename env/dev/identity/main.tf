# =============================================================================
# DEV - managed identity. Deployed by deploy-dev-identity.yml (after your approval).
# Own folder and own state, so it is planned and deployed apart from storage.
# =============================================================================

module "identity" {
  source              = "../../../modules/managed-identity"
  name                = "id-security-demo-${local.env}"
  resource_group_name = local.resource_group_name
  tags                = local.tags
}
