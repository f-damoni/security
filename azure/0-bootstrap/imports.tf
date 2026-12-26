# These were created before Terraform managed them (by the Azure CLI, or by an
# apply that was cut off). "import" adopts them into the state instead of
# creating them again. Safe to keep: once imported, an import block does nothing.
import {
  to = azurerm_resource_group.rg
  id = "/subscriptions/37fecbb4-1d58-468a-bf8c-1a87bbecc473/resourceGroups/rg-security-demo"
}
import {
  to = azurerm_storage_account.state
  id = "/subscriptions/37fecbb4-1d58-468a-bf8c-1a87bbecc473/resourceGroups/rg-security-demo/providers/Microsoft.Storage/storageAccounts/sttfstate37fecb"
}
import {
  to = azurerm_storage_container.tfstate
  id = "/subscriptions/37fecbb4-1d58-468a-bf8c-1a87bbecc473/resourceGroups/rg-security-demo/providers/Microsoft.Storage/storageAccounts/sttfstate37fecb/blobServices/default/containers/tfstate"
}
import {
  to = azurerm_management_lock.state
  id = "/subscriptions/37fecbb4-1d58-468a-bf8c-1a87bbecc473/resourceGroups/rg-security-demo/providers/Microsoft.Storage/storageAccounts/sttfstate37fecb/providers/Microsoft.Authorization/locks/do-not-delete-terraform-state"
}
