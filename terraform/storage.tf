locals {
  required_lakehouse_containers = toset([
    "bronze",
    "silver",
    "gold",
    "quarantine",
  ])
}

resource "azurerm_storage_account" "lakehouse" {
  name                            = local.storage_account_name
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  account_tier                    = "Standard"
  account_replication_type        = var.storage_replication_type
  account_kind                    = "StorageV2"
  is_hns_enabled                  = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true
  tags                            = local.common_tags

  blob_properties {
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }
}

resource "azurerm_storage_container" "lakehouse" {
  for_each = setunion(var.lakehouse_containers, local.required_lakehouse_containers)

  name                  = each.value
  storage_account_name  = azurerm_storage_account.lakehouse.name
  container_access_type = "private"
}
