# =============================================================================
# MODULE: user-assigned managed identity (free).
#
# An identity an Azure resource (VM, container app, function...) can use to log
# in to other Azure services WITHOUT a password or key: Azure handles the token.
#
# Security: the module gives the identity NO rights. Whoever uses it adds only
# the role assignments that resource needs, on the smallest scope (least privilege).
# =============================================================================

resource "azurerm_user_assigned_identity" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}
