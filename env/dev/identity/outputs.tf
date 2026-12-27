# Values shown after apply and usable by other code.

output "identity_client_id" {
  description = "Client ID of the managed identity. Not secret."
  value       = module.identity.client_id
}
