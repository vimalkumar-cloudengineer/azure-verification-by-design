# Automated patching

Patching runs on a schedule through Azure Update Manager, defined in Terraform.

## How it works

- A maintenance configuration (`InGuestPatch`) installs Critical and Security updates in a weekly window and reboots only if required.
- A dynamic scope adds any VM tagged `patch-group = weekly` at run time, so new machines are covered without a code change.
- Other update classifications are left out on purpose: they go through a planned change.

## Prerequisites on each VM

Customer-managed schedules need the VM's patch orchestration set to `AutomaticByPlatform` with the user-schedule safety check bypass turned on. In Terraform that is `patch_mode = "AutomaticByPlatform"` and `bypass_platform_safety_checks_on_user_schedule_enabled = true` on the VM resource.

## Deploy

```bash
cp example.tfvars env.tfvars   # set your own values
terraform init -backend-config=...
terraform plan  -var-file=env.tfvars
terraform apply -var-file=env.tfvars
```

## Next

- Assign the built-in policy for periodic update assessment so missing patches show up between windows.
- Add pre and post maintenance events for health checks.
