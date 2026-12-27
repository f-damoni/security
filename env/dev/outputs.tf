# Values shown after apply and usable by other code.

output "storage_account_name" {
  description = "Name of the storage account."
  value       = module.storage.name
}
