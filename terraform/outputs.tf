output "resource_group_name" {
  description = "Azure resource group that contains the platform resources."
  value       = azurerm_resource_group.main.name
}

output "location" {
  description = "Azure region used for the deployment."
  value       = azurerm_resource_group.main.location
}

output "storage_account_name" {
  description = "ADLS Gen2 storage account name for .env."
  value       = azurerm_storage_account.lakehouse.name
}

output "storage_account_dfs_endpoint" {
  description = "DFS endpoint used by abfss:// Spark paths."
  value       = azurerm_storage_account.lakehouse.primary_dfs_endpoint
}

output "storage_account_primary_key" {
  description = "ADLS Gen2 storage key for AZURE_STORAGE_ACCOUNT_KEY."
  value       = azurerm_storage_account.lakehouse.primary_access_key
  sensitive   = true
}

output "lakehouse_container_names" {
  description = "Created Bronze, Silver, Gold, and quarantine filesystems."
  value       = sort([for container in azurerm_storage_container.lakehouse : container.name])
}

output "acr_name" {
  description = "Azure Container Registry name."
  value       = azurerm_container_registry.main.name
}

output "acr_login_server" {
  description = "ACR login server for Docker image tags."
  value       = azurerm_container_registry.main.login_server
}

output "aks_cluster_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.main.name
}

output "kube_config" {
  description = "Raw kubeconfig for the AKS cluster. Prefer az aks get-credentials for local use."
  value       = azurerm_kubernetes_cluster.main.kube_config_raw
  sensitive   = true
}
