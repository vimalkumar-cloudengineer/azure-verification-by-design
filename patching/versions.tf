terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Partial configuration, filled in with -backend-config at init time.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
}
