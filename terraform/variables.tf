variable "subscription_id" {
  description = "Azure subscription ID. Leave null to use the Azure CLI or environment default."
  type        = string
  default     = null
}

variable "project_name" {
  description = "Short project name used for resource naming and tags."
  type        = string
  default     = "streamingetl"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{2,30}$", var.project_name))
    error_message = "project_name must start with a letter and contain only letters, numbers, or hyphens."
  }
}

variable "environment" {
  description = "Deployment environment label."
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^[a-z0-9-]{2,16}$", var.environment))
    error_message = "environment must be lowercase letters, numbers, or hyphens."
  }
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Name of the Azure resource group."
  type        = string
  default     = "streamingetl-rg"
}

variable "storage_account_name" {
  description = "Optional globally unique ADLS Gen2 storage account name. Leave blank to generate one."
  type        = string
  default     = ""

  validation {
    condition     = var.storage_account_name == "" || can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3-24 lowercase letters or numbers."
  }
}

variable "storage_replication_type" {
  description = "Replication type for the ADLS Gen2 storage account."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.storage_replication_type)
    error_message = "storage_replication_type must be one of LRS, GRS, RAGRS, ZRS, GZRS, or RAGZRS."
  }
}

variable "lakehouse_containers" {
  description = "ADLS Gen2 filesystems used by the medallion lakehouse."
  type        = set(string)
  default     = ["bronze", "silver", "gold", "quarantine"]

  validation {
    condition = alltrue([
      for container in var.lakehouse_containers :
      can(regex("^[a-z0-9](?:[a-z0-9-]{1,61}[a-z0-9])?$", container))
    ])
    error_message = "lakehouse container names must be valid Azure container names."
  }
}

variable "acr_name" {
  description = "Optional globally unique Azure Container Registry name. Leave blank to generate one."
  type        = string
  default     = ""

  validation {
    condition     = var.acr_name == "" || can(regex("^[a-z0-9]{5,50}$", var.acr_name))
    error_message = "acr_name must be 5-50 lowercase letters or numbers."
  }
}

variable "acr_sku" {
  description = "Azure Container Registry SKU."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.acr_sku)
    error_message = "acr_sku must be Basic, Standard, or Premium."
  }
}

variable "aks_cluster_name" {
  description = "Name of the AKS cluster."
  type        = string
  default     = "streamingetl-aks"
}

variable "aks_dns_prefix" {
  description = "DNS prefix for the AKS cluster API server."
  type        = string
  default     = "streamingetl"
}

variable "kubernetes_version" {
  description = "Optional Kubernetes version. Leave null to use Azure's default for the region."
  type        = string
  default     = null
}

variable "aks_node_vm_size" {
  description = "VM size for the default AKS node pool."
  type        = string
  default     = "Standard_DS3_v2"
}

variable "aks_node_count" {
  description = "Initial node count for the default AKS node pool."
  type        = number
  default     = 3

  validation {
    condition     = var.aks_node_count >= 1
    error_message = "aks_node_count must be at least 1."
  }
}

variable "aks_min_node_count" {
  description = "Minimum node count for AKS cluster autoscaler."
  type        = number
  default     = 2

  validation {
    condition     = var.aks_min_node_count >= 1
    error_message = "aks_min_node_count must be at least 1."
  }
}

variable "aks_max_node_count" {
  description = "Maximum node count for AKS cluster autoscaler."
  type        = number
  default     = 6

  validation {
    condition     = var.aks_max_node_count >= var.aks_min_node_count
    error_message = "aks_max_node_count must be greater than or equal to aks_min_node_count."
  }
}

variable "tags" {
  description = "Additional tags to apply to Azure resources."
  type        = map(string)
  default     = {}
}
