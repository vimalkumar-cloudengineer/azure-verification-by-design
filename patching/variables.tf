variable "name_prefix" {
  description = "Prefix for the maintenance configuration names. Each patch group adds its own suffix."
  type        = string
  default     = "mc-security-patching"
}

variable "resource_group_name" {
  description = "Existing resource group that holds the maintenance configurations."
  type        = string
}

variable "location" {
  description = "Region of the maintenance configurations, for example centralindia."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a region name in lower case with no spaces, for example centralindia."
  }
}

variable "time_zone" {
  description = "Windows time zone name for every window, for example India Standard Time."
  type        = string
  default     = "India Standard Time"
}

variable "patch_group_tag_name" {
  description = "Tag that places a VM in a patch group. The tag value picks the group. Must match the tag in the policies stack."
  type        = string
  default     = "patch-group"
}

variable "patch_groups" {
  description = <<-EOT
    Patch groups, keyed by the patch group tag value. Each group gets its own
    maintenance window, so machines that back each other up (for example two
    domain controllers or two web servers) can sit in different groups and never
    reboot at the same time. window_start sets the first window; later windows
    follow recur_every.
  EOT
  type = map(object({
    window_start = string
    duration     = optional(string, "03:00")
    recur_every  = string
  }))

  validation {
    condition     = length(var.patch_groups) > 0
    error_message = "Define at least one patch group."
  }

  validation {
    condition     = alltrue([for g in values(var.patch_groups) : can(regex("^\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}$", g.window_start))])
    error_message = "window_start must use the format YYYY-MM-DD hh:mm."
  }

  validation {
    condition     = alltrue([for g in values(var.patch_groups) : can(regex("^(0[12]:[0-5]\\d|03:([0-4]\\d|5[0-5]))$", g.duration))])
    error_message = "duration must be between 01:00 and 03:55 (hh:mm)."
  }

  validation {
    condition     = alltrue([for k in keys(var.patch_groups) : can(regex("^[a-z0-9-]{1,20}$", k))])
    error_message = "Patch group names must be 1 to 20 lower-case letters, digits or hyphens."
  }
}

variable "tags" {
  description = "Tags for the maintenance configurations."
  type        = map(string)
  default     = {}
}
