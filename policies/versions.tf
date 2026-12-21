terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Partial configuration. Pass the storage account, container and key with
  # -backend-config at init time (see drift-detection/README.md).
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
}
