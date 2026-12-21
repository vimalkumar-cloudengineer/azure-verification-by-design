#!/usr/bin/env bash
# Creates the storage for Terraform state, once, before any stack is deployed.
# Run it signed in with az login as someone who can create resources in the
# chosen subscription.
#
# Usage: create-state-storage.sh <resource-group> <storage-account> <location> [container]
#
# What it sets up:
#   - storage account with shared key access off (Entra ID sign-in only),
#     public blob access off, TLS 1.2 minimum, HTTPS only
#   - blob versioning and 30-day soft delete, so a damaged state can be restored
#   - a delete lock on the resource group
set -euo pipefail

rg="${1:?resource group name}"
sa="${2:?storage account name (3-24 lower-case letters and digits, globally unique)}"
location="${3:?region, for example centralindia}"
container="${4:-tfstate}"

az group create --name "$rg" --location "$location" --output none

az storage account create \
  --name "$sa" \
  --resource-group "$rg" \
  --location "$location" \
  --sku Standard_ZRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --https-only true \
  --allow-blob-public-access false \
  --allow-shared-key-access false \
  --output none

az storage account blob-service-properties update \
  --account-name "$sa" \
  --resource-group "$rg" \
  --enable-versioning true \
  --enable-delete-retention true \
  --delete-retention-days 30 \
  --enable-container-delete-retention true \
  --container-delete-retention-days 30 \
  --output none

# Management-plane call, so it works before anyone holds a data-plane role.
az storage container-rm create \
  --name "$container" \
  --storage-account "$sa" \
  --resource-group "$rg" \
  --public-access off \
  --output none

az lock create --name "lock-tfstate" --resource-group "$rg" --lock-type CanNotDelete --output none

cat <<OUT
State storage is ready. Put these in backend.hcl:
resource_group_name  = "$rg"
storage_account_name = "$sa"
container_name       = "$container"
use_azuread_auth     = true

Whoever runs Terraform needs Storage Blob Data Contributor on the container
(Storage Blob Data Reader for drift detection). See docs/identity-setup.md.
OUT
