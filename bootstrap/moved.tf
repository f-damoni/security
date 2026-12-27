# The original "deploy" identity became "deploy-dev" when prod was added.
# "moved" keeps the same app (same client ID, same trust, same roles) under its new name,
# instead of deleting it and creating a new one.
moved {
  from = azuread_application.gh["deploy"]
  to   = azuread_application.gh["deploy-dev"]
}
moved {
  from = azuread_service_principal.gh["deploy"]
  to   = azuread_service_principal.gh["deploy-dev"]
}
moved {
  from = azuread_application_federated_identity_credential.gh["deploy-env-azure-dev"]
  to   = azuread_application_federated_identity_credential.gh["deploy-dev-env-azure-dev"]
}
moved {
  from = azurerm_role_assignment.gh_rg["deploy-Contributor"]
  to   = azurerm_role_assignment.gh_rg["deploy-dev@dev"]
}
moved {
  from = azurerm_role_assignment.gh_rg["plan-Reader"]
  to   = azurerm_role_assignment.gh_rg["plan@dev"]
}
moved {
  from = azurerm_role_assignment.gh_state["deploy"]
  to   = azurerm_role_assignment.gh_state["deploy-dev"]
}
