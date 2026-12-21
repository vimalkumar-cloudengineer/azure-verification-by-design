# Azure Update Manager schedules, one per patch group. Only Critical and
# Security updates are installed automatically; everything else stays a
# planned change.
resource "azurerm_maintenance_configuration" "patching" {
  for_each = var.patch_groups

  name                     = "${var.name_prefix}-${each.key}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  scope                    = "InGuestPatch"
  in_guest_user_patch_mode = "User"
  tags                     = var.tags

  window {
    start_date_time = each.value.window_start
    duration        = each.value.duration
    time_zone       = var.time_zone
    recur_every     = each.value.recur_every
  }

  install_patches {
    reboot = "IfRequired"

    linux {
      classifications_to_include = ["Critical", "Security"]
    }

    windows {
      classifications_to_include = ["Critical", "Security"]
    }
  }
}

# Dynamic scope: any VM in the subscription tagged with this group's value is
# picked up at run time, so new machines are covered without a code change.
#
# A VM is only patched by a schedule if its patch mode is AutomaticByPlatform
# with the user-schedule safety check bypass on. The policy
# vm-patch-orchestration-for-schedules in the policies stack flags tagged VMs
# that are not set up that way, so none miss their window silently.
resource "azurerm_maintenance_assignment_dynamic_scope" "by_tag" {
  for_each = var.patch_groups

  name                         = "${var.name_prefix}-${each.key}-by-tag"
  maintenance_configuration_id = azurerm_maintenance_configuration.patching[each.key].id

  filter {
    resource_types = ["Microsoft.Compute/virtualMachines"]
    os_types       = ["Windows", "Linux"]
    tag_filter     = "Any"

    tags {
      tag    = var.patch_group_tag_name
      values = [each.key]
    }
  }
}
