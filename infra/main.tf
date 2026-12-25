data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "main" {
    name = "rg-${var.project_prefix}"
    location = var.location
}

resource "azurerm_virtual_network" "main" {
    name = "vnet-${var.project_prefix}"
    address_space = ["10.0.0.0/16"]
    location = azurerm_resource_group.main.location
    resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_subnet" "app" {
  name = "snet-app"
  resource_group_name = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes = ["10.0.1.0/24"]

  delegation {
    name = "app-service-delegation"
    service_delegation {
      name = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}

resource "azurerm_subnet" "data" {
  name = "snet-data"
  resource_group_name = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes = ["10.0.2.0/24"]
}

resource "azurerm_network_security_group" "data" {
  name = "nsg-data-${var.project_prefix}"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name = "AllowAppSubnetInbound"
    priority = 100
    direction = "Inbound"
    access = "Allow"
    protocol = "Tcp"
    source_port_range = "*"
    destination_port_ranges = ["1433", "443"]
    source_address_prefix = "10.0.1.0/24"
    destination_address_prefix = "10.0.2.0/24"
  }

  security_rule {
    name = "DenyInternetInbound"
    priority = 4000
    direction = "Inbound"
    access = "Deny"
    protocol = "*"
    source_port_range = "*"
    destination_port_range = "*"
    source_address_prefix = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "data" {
  subnet_id = azurerm_subnet.data.id
  network_security_group_id = azurerm_network_security_group.data.id
}

resource "azurerm_key_vault" "main" {
  name = "kv-${var.project_prefix}-01"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tenant_id = data.azurerm_client_config.current.tenant_id
  sku_name = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 7
  purge_protection_enabled = false
}

# Managed Identity for the ASP.NET Core API
resource "azurerm_user_assigned_identity" "api" {
  name = "id-${var.project_prefix}-api"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# Grant own account permission to create/manage secrets in Key Vault
resource "azurerm_role_assignment" "kv_secrets_officer_me" {
  scope = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id = data.azurerm_client_config.current.object_id
}

# Grant the API's Managed Identity read-only access to secrets (least privilege)
resource "azurerm_role_assignment" "kv_secrets_user_api" {
  scope = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id = azurerm_user_assigned_identity.api.principal_id
}
