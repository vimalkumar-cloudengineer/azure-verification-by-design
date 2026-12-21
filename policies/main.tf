# Every JSON file in ./definitions becomes a custom policy definition.
# Adding a guardrail is a pull request that adds one file.
locals {
  definitions = {
    for f in fileset("${path.module}/definitions", "*.json") :
    trimsuffix(f, ".json") => jsondecode(file("${path.module}/definitions/${f}")).properties
  }

  # Shared values passed from the initiative into any definition that declares
  # a parameter with the same name.
  shared_parameter_map = {
    tagName                = "[parameters('tagName')]"
    listOfAllowedLocations = "[parameters('allowedLocations')]"
    patchTagName           = "[parameters('patchTagName')]"
  }

  # Each definition with an effect parameter gets its own initiative-level
  # effect parameter, so every policy can be staged (Audit, then Deny) or
  # switched off (Disabled) on its own. That is also the kill switch for the
  # self-healing Modify policies.
  effect_parameter_names = {
    for name, d in local.definitions : name => "effect_${replace(name, "-", "_")}"
    if contains(keys(d.parameters), "effect")
  }

  self_healing = {
    for name, d in local.definitions : name => contains(try(d.parameters.effect.allowedValues, []), "Modify")
  }

  effective_effects = {
    for name, _ in local.effect_parameter_names :
    name => lookup(var.policy_effects, name, local.self_healing[name] ? var.modify_effect : var.effect)
  }

  reference_parameters = {
    for name, d in local.definitions : name => merge(
      {
        for p in keys(d.parameters) : p => { value = local.shared_parameter_map[p] }
        if contains(keys(local.shared_parameter_map), p)
      },
      {
        for n, p in local.effect_parameter_names : "effect" => { value = "[parameters('${p}')]" }
        if n == name
      }
    )
  }

  initiative_effect_parameters = {
    for name, p in local.effect_parameter_names : p => {
      type          = "String"
      allowedValues = local.definitions[name].parameters.effect.allowedValues
      defaultValue  = local.definitions[name].parameters.effect.defaultValue
      metadata      = { displayName = "Effect: ${local.definitions[name].displayName}" }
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

  parameters = jsonencode(merge(
    {
      tagName = {
        type     = "String"
        metadata = { displayName = "Required tag name" }
      }
      allowedLocations = {
        type     = "Array"
        metadata = { displayName = "Allowed locations", strongType = "location" }
      }
      patchTagName = {
        type         = "String"
        defaultValue = "patch-group"
        metadata     = { displayName = "Patch group tag name" }
      }
    },
    local.initiative_effect_parameters
  ))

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
  not_scopes           = var.not_scopes

  # The identity lets the Modify policy add missing tags.
  identity {
    type = "SystemAssigned"
  }

  parameters = jsonencode(merge(
    {
      tagName          = { value = var.required_tag_name }
      allowedLocations = { value = var.allowed_locations }
      patchTagName     = { value = var.patch_group_tag_name }
    },
    { for name, p in local.effect_parameter_names : p => { value = local.effective_effects[name] } }
  ))

  non_compliance_message {
    content = "Blocked or flagged by the platform baseline. See the policies folder in the platform repo."
  }

  lifecycle {
    precondition {
      condition     = alltrue([for k in keys(var.policy_effects) : contains(keys(local.effect_parameter_names), k)])
      error_message = "policy_effects has a key that is not a definition file name in policies/definitions."
    }
    precondition {
      condition = alltrue([
        for name, e in local.effective_effects : contains(local.definitions[name].parameters.effect.allowedValues, e)
      ])
      error_message = "An effect in policy_effects is not allowed for that policy. Audit/Deny policies take Audit, Deny or Disabled; Modify policies take Modify or Disabled."
    }
  }
}

# The Modify policy needs Tag Contributor to add tags. Assigned at the
# management group, this lets the assignment's identity read every resource
# below it and change tags on any of them. It cannot change anything else.
resource "azurerm_role_assignment" "remediation_tags" {
  scope                = var.management_group_id
  role_definition_name = "Tag Contributor"
  principal_id         = azurerm_management_group_policy_assignment.baseline.identity[0].principal_id
}
