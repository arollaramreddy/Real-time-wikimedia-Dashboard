terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
}

resource "random_string" "suffix" {
  length  = 6
  lower   = true
  numeric = true
  special = false
  upper   = false
}

locals {
  normalized_project_name = replace(lower(var.project_name), "/[^a-z0-9]/", "")
  name_prefix             = substr(local.normalized_project_name, 0, 18)
  storage_account_name    = var.storage_account_name != "" ? lower(var.storage_account_name) : substr("${local.name_prefix}${random_string.suffix.result}", 0, 24)
  acr_name                = var.acr_name != "" ? lower(var.acr_name) : substr("${local.name_prefix}${random_string.suffix.result}", 0, 50)

  common_tags = merge(
    {
      project     = var.project_name
      environment = var.environment
      managed_by  = "terraform"
    },
    var.tags,
  )
}

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}
