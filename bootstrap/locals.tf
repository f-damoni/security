# Values used across the bootstrap files.

locals {
  # GitHub's immutable OIDC subject: owner and repo by name AND numeric ID.
  # Safer than names alone: if the repo is renamed or deleted and someone re-creates
  # "f-damoni/security", their tokens won't match. (gh api repos/f-damoni/security/actions/oidc/customization/sub)
  repo     = "f-damoni@313397671/security@1513068270"
  location = "northeurope"
  tags     = { env = "dev", cost-center = "devops", managed-by = "terraform" }
  issuer   = "https://token.actions.githubusercontent.com"
  audience = ["api://AzureADTokenExchange"]
}

# Who is running the bootstrap (the admin): used for ownership and state access.
data "azurerm_client_config" "me" {}
data "azuread_client_config" "me" {}
