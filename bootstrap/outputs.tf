# Client IDs of the GitHub identities. Not secret: they go into GitHub variables
# (AZURE_PLAN_CLIENT_ID, and AZURE_DEPLOY_CLIENT_ID on azure-dev / azure-prod).

output "plan_client_id" { value = azuread_application.gh["plan"].client_id }
output "deploy_dev_client_id" { value = azuread_application.gh["deploy-dev"].client_id }
output "deploy_prod_client_id" { value = azuread_application.gh["deploy-prod"].client_id }
