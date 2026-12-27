# Values the calling code can use, e.g. to give the identity a role.

output "id" {
  description = "Resource ID, to attach the identity to a resource."
  value       = azurerm_user_assigned_identity.this.id
}

output "principal_id" {
  description = "Object ID, to give the identity a role (azurerm_role_assignment)."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "client_id" {
  description = "Client ID, used by apps that log in with this identity. Not secret."
  value       = azurerm_user_assigned_identity.this.client_id
}
