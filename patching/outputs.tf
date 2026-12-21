output "maintenance_configuration_ids" {
  description = "Maintenance configuration IDs, keyed by patch group."
  value       = { for k, m in azurerm_maintenance_configuration.patching : k => m.id }
}
