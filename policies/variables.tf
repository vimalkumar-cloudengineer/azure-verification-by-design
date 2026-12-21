variable "management_group_id" {
  description = "Full resource ID of the management group where the definitions, initiative and assignment live, for example /providers/Microsoft.Management/managementGroups/platform-root."
  type        = string
}

variable "location" {
  description = "Region for the managed identity of the policy assignment."
  type        = string
}

variable "required_tag_name" {
  description = "Tag that every resource group must carry and that resources inherit."
  type        = string
  default     = "owner"
}

variable "allowed_locations" {
  description = "Regions where resources may be deployed."
  type        = list(string)
}

variable "effect" {
  description = "Effect for the guardrail policies. Start with Audit, move to Deny once compliance is clean."
  type        = string
  default     = "Audit"

  validation {
    condition     = contains(["Audit", "Deny", "Disabled"], var.effect)
    error_message = "effect must be Audit, Deny or Disabled."
  }
}
