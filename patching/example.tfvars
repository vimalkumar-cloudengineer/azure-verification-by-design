# Copy to env.tfvars and set your own values. Real tfvars files are git-ignored.
resource_group_name  = "rg-platform-management"
location             = "centralindia"
time_zone            = "India Standard Time"
patch_group_tag_name = "patch-group"

# Two waves a day apart, so paired machines never reboot together.
# Tag a VM patch-group = wave-1 or patch-group = wave-2.
patch_groups = {
  wave-1 = {
    window_start = "2027-03-06 22:00"
    recur_every  = "1Week Saturday"
  }
  wave-2 = {
    window_start = "2027-03-07 22:00"
    recur_every  = "1Week Sunday"
  }
}
