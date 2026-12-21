# Azure Update Manager schedule. Only Critical and Security updates are
# installed automatically; everything else stays a planned change.
resource "azurerm_maintenance_configuration" "patching" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  scope                    = "InGuestPatch"
  in_guest_user_patch_mode = "User"
  tags                     = var.tags

  window {
    start_date_time = var.window_start
    duration        = var.window_duration
    time_zone       = var.time_zone
    recur_every     = var.recur_every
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

# Dynamic scope: any VM in the subscription with the patch group tag is
# picked up at run time, so new machines are covered without a code change.
resource "azurerm_maintenance_assignment_dynamic_scope" "by_tag" {
  name                         = "${var.name}-by-tag"
  maintenance_configuration_id = azurerm_maintenance_configuration.patching.id

  filter {
    resource_types = ["Microsoft.Compute/virtualMachines"]
    os_types       = ["Windows", "Linux"]
    tag_filter     = "Any"

    tags {
      tag    = var.patch_group_tag.name
      values = [var.patch_group_tag.value]
    }
  }
}
