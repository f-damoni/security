# Created earlier with the Azure CLI; adopted into Terraform.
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
