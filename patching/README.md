# Automated patching

Patching runs on schedules through Azure Update Manager, defined in Terraform.

## How it works

- Each patch group gets its own maintenance configuration (`InGuestPatch`) and window. Critical and Security updates are installed, with a reboot only if required.
- A VM joins a group through its tag, `patch-group = <group>`. A dynamic scope picks tagged VMs up at run time, so new machines are covered without a code change.
- Several groups on different days keep the reboot blast radius small: put machines that back each other up in different groups.
- Other update classifications are left out on purpose: they go through a planned change.

## The prerequisite that is easy to miss

A schedule only patches a VM whose patch orchestration is `AutomaticByPlatform` with the user-schedule safety check bypass turned on. In Terraform that is `patch_mode = "AutomaticByPlatform"` and `bypass_platform_safety_checks_on_user_schedule_enabled = true` on the VM. A tagged VM without it would silently miss every window, so the policy `vm-patch-orchestration-for-schedules` in the policies stack flags it.

## Deploy

```bash
cp patching/example.tfvars patching/env.tfvars   # set your own values
terraform -chdir=patching init -backend-config=../backend.hcl -backend-config=key=patching.tfstate
terraform -chdir=patching plan  -var-file=env.tfvars -out=patching.tfplan
terraform -chdir=patching apply patching.tfplan
```

## Next

- Assign the built-in policy for periodic update assessment so missing patches show up between windows.
- Add pre and post maintenance events for health checks.
