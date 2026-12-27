# The dev account was created before modules existed, under the old address.
# "moved" tells Terraform it's the same account, so it is NOT deleted and re-created.
moved {
  from = azurerm_storage_account.sa
  to   = module.storage.azurerm_storage_account.this
}
