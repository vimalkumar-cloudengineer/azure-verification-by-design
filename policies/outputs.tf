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

output "self_healing_reference_ids" {
  description = "Initiative reference IDs of the policies that can fix resources (Modify). The remediation script finds these on its own; this output is for reference."
  value       = [for name, healing in local.self_healing : name if healing]
}

output "effective_effects" {
  description = "The effect each policy runs with after defaults and per-policy overrides."
  value       = local.effective_effects
}
