# Copy to env.tfvars and set your own values. env.tfvars is git-ignored.
management_group_id = "/providers/Microsoft.Management/managementGroups/platform-root"
location            = "centralindia"
required_tag_name   = "owner"
allowed_locations   = ["centralindia", "southindia"]
effect              = "Audit"
