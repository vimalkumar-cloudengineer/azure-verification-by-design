variable "management_group_id" {
  description = "Full resource ID of the management group where the definitions, initiative and assignment live, for example /providers/Microsoft.Management/managementGroups/platform-root."
  type        = string

  validation {
    condition     = can(regex("^/providers/Microsoft.Management/managementGroups/[A-Za-z0-9._()-]{1,90}$", var.management_group_id))
    error_message = "management_group_id must look like /providers/Microsoft.Management/managementGroups/<name>."
  }
}

variable "location" {
  description = "Region for the managed identity of the policy assignment, for example centralindia."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a region name in lower case with no spaces, for example centralindia."
  }
}

variable "required_tag_name" {
  description = "Tag that every resource group must carry and that resources inherit when they do not set it themselves."
  type        = string
  default     = "owner"

  validation {
    condition     = length(trimspace(var.required_tag_name)) > 0
    error_message = "required_tag_name must not be empty."
  }
}

variable "allowed_locations" {
  description = "Regions where resources and resource groups may be created. Resources with the location global are not affected."
  type        = list(string)

  validation {
    condition     = length(var.allowed_locations) > 0
    error_message = "allowed_locations needs at least one region."
  }
}

variable "patch_group_tag_name" {
  description = "Tag that adds a VM to a patch schedule. Must match the tag used in the patching stack."
  type        = string
  default     = "patch-group"
}

variable "effect" {
  description = "Default effect for the guardrails that can audit or deny. Start with Audit, then move policies to Deny one at a time with policy_effects."
  type        = string
  default     = "Audit"

  validation {
    condition     = contains(["Audit", "Deny", "Disabled"], var.effect)
    error_message = "effect must be Audit, Deny or Disabled."
  }
}

variable "modify_effect" {
  description = "Default effect for the self-healing (Modify) guardrails. Disabled stops them changing resources."
  type        = string
  default     = "Modify"

  validation {
    condition     = contains(["Modify", "Disabled"], var.modify_effect)
    error_message = "modify_effect must be Modify or Disabled."
  }
}

variable "policy_effects" {
  description = "Per-policy effect, keyed by definition file name without .json. Overrides effect and modify_effect, so each policy can move from Audit to Deny on its own, or be switched off."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for v in values(var.policy_effects) : contains(["Audit", "Deny", "Disabled", "Modify"], v)])
    error_message = "Each value in policy_effects must be Audit, Deny, Disabled or Modify."
  }
}

variable "not_scopes" {
  description = "Resource IDs (subscriptions, resource groups or resources) that the baseline assignment does not apply to, for example a sandbox subscription."
  type        = list(string)
  default     = []
}
