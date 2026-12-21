# Copy to env.tfvars and set your own values. Real tfvars files are git-ignored.
management_group_id  = "/providers/Microsoft.Management/managementGroups/platform-root"
location             = "centralindia"
required_tag_name    = "owner"
allowed_locations    = ["centralindia", "southindia"]
patch_group_tag_name = "patch-group"

# Every audit/deny policy starts at Audit. The self-healing policy starts at Modify.
effect        = "Audit"
modify_effect = "Modify"

# Move policies to Deny one at a time once their compliance report is clean.
policy_effects = {
  # "storage-https-only"              = "Deny"
  # "inherit-tag-from-resource-group" = "Disabled"  # kill switch for self-healing
}

# Scopes the baseline does not apply to, for example a sandbox subscription.
not_scopes = [
  # "/subscriptions/00000000-0000-0000-0000-000000000000",
]
