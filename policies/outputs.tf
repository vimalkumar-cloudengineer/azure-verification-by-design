output "policy_definition_ids" {
  description = "Custom policy definition IDs, keyed by file name."
  value       = { for k, d in azurerm_policy_definition.this : k => d.id }
}

output "initiative_id" {
  description = "ID of the baseline initiative."
  value       = azurerm_management_group_policy_set_definition.baseline.id
}

output "assignment_id" {
  description = "ID of the baseline assignment. The remediation workflow needs it."
  value       = azurerm_management_group_policy_assignment.baseline.id
}
