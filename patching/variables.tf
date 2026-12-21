variable "name" {
  description = "Name of the maintenance configuration."
  type        = string
  default     = "mc-weekly-security-patching"
}

variable "resource_group_name" {
  description = "Existing resource group that holds the maintenance configuration."
  type        = string
}

variable "location" {
  description = "Region of the maintenance configuration."
  type        = string
}

variable "window_start" {
  description = "First maintenance window start, in the format YYYY-MM-DD hh:mm."
  type        = string
}

variable "window_duration" {
  description = "Length of each maintenance window, hh:mm."
  type        = string
  default     = "03:00"
}

variable "time_zone" {
  description = "Windows time zone name for the window, for example India Standard Time."
  type        = string
  default     = "India Standard Time"
}

variable "recur_every" {
  description = "How often the window repeats, for example 1Week Sunday."
  type        = string
  default     = "1Week Sunday"
}

variable "patch_group_tag" {
  description = "Machines with this tag name and value join the schedule automatically."
  type = object({
    name  = string
    value = string
  })
  default = {
    name  = "patch-group"
    value = "weekly"
  }
}

variable "tags" {
  description = "Tags for the maintenance configuration."
  type        = map(string)
  default     = {}
}
