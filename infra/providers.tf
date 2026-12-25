terraform {
    required_version = ">= 1.6.0"
    required_providers {
        azurerm = {
            source = "hashicorp/azurerm"
            version = "~> 4.0"
        }
    }

    backend "azurerm" {
        resource_group_name  = "rg-tfstate-tlgw"
        storage_account_name = "sttfstatetlgwcs26"
        container_name       = "tfstate"
        key                  = "dev.terraform.tfstate"
        use_azuread_auth     = true
    }
}

provider "azurerm" {
    features {}
    subscription_id = var.subscription_id
    resource_provider_registrations = "none"
}