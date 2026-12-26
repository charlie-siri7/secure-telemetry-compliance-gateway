variable "subscription_id" {
    description = "Azure Subscription ID"
    type = string
}

variable "location" {
    description = "Azure region for all resources"
    type = string
    default = "eastus2"
}

variable "project_prefix" {
    description = "Prefix for resource naming"
    type = string
    default = "tlgw-dev"
}

variable "sql_admin_password" {
  description = "Administrator password for Azure SQL Server"
  type = string
  sensitive = true
}
