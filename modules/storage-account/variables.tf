# Inputs: only what differs between projects. Everything else is fixed in main.tf.
variable "name" {
  description = "Storage account name: globally unique, 3-24 lowercase letters and digits."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Use 3-24 lowercase letters and digits only."
  }
}

variable "resource_group_name" {
  description = "Existing resource group to create the account in."
  type        = string
}

variable "location" {
  description = "Azure region. westeurope refuses new resources on this subscription."
  type        = string
  default     = "northeurope"
}

variable "tags" {
  description = "Tags for cost reports. env and cost-center are required."
  type        = map(string)
  validation {
    condition     = contains(keys(var.tags), "env") && contains(keys(var.tags), "cost-center")
    error_message = "Tags must include env and cost-center."
  }
}

variable "soft_delete_days" {
  description = "How many days deleted blobs and containers can be restored."
  type        = number
  default     = 7
}
