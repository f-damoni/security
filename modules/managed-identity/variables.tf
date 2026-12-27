# Inputs: only what differs between projects. Everything else is fixed in main.tf.
variable "name" {
  description = "Identity name: 3-128 letters, digits, hyphens or underscores, starting with a letter or digit."
  type        = string
  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,127}$", var.name))
    error_message = "Use 3-128 letters, digits, - or _, starting with a letter or digit."
  }
}

variable "resource_group_name" {
  description = "Existing resource group to create the identity in."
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
