# ---------- GitHub identities (OIDC) ----------
locals {
  identities = {
    plan = {
      # pull requests, main and the nightly drift check may run plan (read-only)
      subjects = {
        pull-request = "repo:${local.repo}:pull_request"
        main         = "repo:${local.repo}:ref:refs/heads/main"
      }
      roles = { dev = "Reader", prod = "Reader" }
    }
    deploy-dev = {
      # only jobs in the azure-dev environment, which needs manual approval
      subjects = {
        env-azure-dev = "repo:${local.repo}:environment:azure-dev"
      }
      roles = { dev = "Contributor" }
    }
    deploy-prod = {
      # only jobs in the azure-prod environment, which needs manual approval
      subjects = {
        env-azure-prod = "repo:${local.repo}:environment:azure-prod"
      }
      roles = { prod = "Contributor" }
    }
  }
  federated = merge([
    for id, cfg in local.identities : {
      for name, subject in cfg.subjects : "${id}-${name}" => { id = id, name = name, subject = subject }
    }
  ]...)
  # one entry per identity + environment, e.g. "deploy-dev@dev" => Contributor on the dev group
  rg_roles = merge([
    for id, cfg in local.identities : { for env, role in cfg.roles : "${id}@${env}" => { id = id, env = env, role = role } }
  ]...)
}

resource "azuread_application" "gh" {
  for_each     = local.identities
  display_name = "github-security-demo-${each.key}"
  owners       = [data.azuread_client_config.me.object_id]
}

resource "azuread_service_principal" "gh" {
  for_each  = local.identities
  client_id = azuread_application.gh[each.key].client_id
  owners    = [data.azuread_client_config.me.object_id]
}

resource "azuread_application_federated_identity_credential" "gh" {
  for_each       = local.federated
  application_id = azuread_application.gh[each.value.id].id
  display_name   = each.value.name
  issuer         = local.issuer
  subject        = each.value.subject
  audiences      = local.audience
}

resource "azurerm_role_assignment" "gh_rg" {
  for_each             = local.rg_roles
  scope                = local.rg_ids[each.value.env]
  role_definition_name = each.value.role
  principal_id         = azuread_service_principal.gh[each.value.id].object_id
  principal_type       = "ServicePrincipal"
}

# All identities read/write the state files (plan takes a lock), nothing else in that account.
resource "azurerm_role_assignment" "gh_state" {
  for_each             = local.identities
  scope                = azurerm_storage_container.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.gh[each.key].object_id
  principal_type       = "ServicePrincipal"
}
