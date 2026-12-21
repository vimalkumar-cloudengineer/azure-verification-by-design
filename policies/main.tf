# Every JSON file in ./definitions becomes a custom policy definition.
# Adding a guardrail is a pull request that adds one file.
locals {
  definitions = {
    for f in fileset("${path.module}/definitions", "*.json") :
    trimsuffix(f, ".json") => jsondecode(file("${path.module}/definitions/${f}")).properties
  }

  # How initiative parameters flow into each definition's parameters.
  initiative_parameter_map = {
    tagName                = "[parameters('tagName')]"
    listOfAllowedLocations = "[parameters('allowedLocations')]"
    effect                 = "[parameters('effect')]"
  }

  # Only pass the shared effect to definitions that support Deny.
  # Modify definitions keep their own default so remediation keeps working.
  reference_parameters = {
    for name, d in local.definitions : name => {
      for p in keys(d.parameters) : p => { value = local.initiative_parameter_map[p] }
      if contains(keys(local.initiative_parameter_map), p) &&
      (p != "effect" || contains(try(d.parameters.effect.allowedValues, []), "Deny"))
    }
  }
}

resource "azurerm_policy_definition" "this" {
  for_each = local.definitions

  name                = each.key
  policy_type         = "Custom"
  mode                = each.value.mode
  display_name        = each.value.displayName
  description         = each.value.description
  management_group_id = var.management_group_id
  metadata            = jsonencode(each.value.metadata)
  parameters          = jsonencode(each.value.parameters)
  policy_rule         = jsonencode(each.value.policyRule)
}

resource "azurerm_management_group_policy_set_definition" "baseline" {
  name                = "vbd-baseline"
  policy_type         = "Custom"
  display_name        = "Verification by design: platform baseline"
  description         = "Baseline guardrails managed as code."
  management_group_id = var.management_group_id

  parameters = jsonencode({
    tagName = {
      type     = "String"
      metadata = { displayName = "Required tag name" }
    }
    allowedLocations = {
      type     = "Array"
      metadata = { displayName = "Allowed locations", strongType = "location" }
    }
    effect = {
      type          = "String"
      allowedValues = ["Audit", "Deny", "Disabled"]
      defaultValue  = "Audit"
      metadata      = { displayName = "Guardrail effect" }
    }
  })

  dynamic "policy_definition_reference" {
    for_each = azurerm_policy_definition.this
    content {
      policy_definition_id = policy_definition_reference.value.id
      reference_id         = policy_definition_reference.key
      parameter_values     = jsonencode(local.reference_parameters[policy_definition_reference.key])
    }
  }
}

resource "azurerm_management_group_policy_assignment" "baseline" {
  name                 = "vbd-baseline"
  display_name         = "Verification by design: platform baseline"
  management_group_id  = var.management_group_id
  policy_definition_id = azurerm_management_group_policy_set_definition.baseline.id
  location             = var.location

  # The identity lets Modify and DeployIfNotExists policies fix resources.
  identity {
    type = "SystemAssigned"
  }

  parameters = jsonencode({
    tagName          = { value = var.required_tag_name }
    allowedLocations = { value = var.allowed_locations }
    effect           = { value = var.effect }
  })

  non_compliance_message {
    content = "Blocked or flagged by the platform baseline. See the policies folder in the platform repo."
  }
}

# Least privilege for the remediation identity: it can only change tags.
resource "azurerm_role_assignment" "remediation_tags" {
  scope                = var.management_group_id
  role_definition_name = "Tag Contributor"
  principal_id         = azurerm_management_group_policy_assignment.baseline.identity[0].principal_id
}
