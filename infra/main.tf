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

resource "azurerm_mssql_server" "main" {
  name = "sql-${var.project_prefix}-cs26"
  resource_group_name = azurerm_resource_group.main.name
  location = azurerm_resource_group.main.location
  version = "12.0"
  administrator_login = "sqladmin_tlgw"
  administrator_login_password = var.sql_admin_password
  minimum_tls_version = "1.2"
}

resource "azurerm_mssql_database" "main" {
  name = "sqldb-${var.project_prefix}"
  server_id = azurerm_mssql_server.main.id
  collation = "SQL_Latin1_General_CP1_CI_AS"
  sku_name = "Basic"
  max_size_gb = 2
  zone_redundant = false
}

# Allows Azure services (Cloud Shell, Portal Query Editor, App Service) to connect
resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  name = "AllowAzureServices"
  server_id = azurerm_mssql_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address = "0.0.0.0"
}

resource "azurerm_service_plan" "api" {
  name                = "asp-tlgw-dev-01"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  os_type             = "Linux"
  sku_name            = "F1"
}

resource "azurerm_linux_web_app" "api" {
  name                = "app-tlgw-dev-cs26"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  service_plan_id     = azurerm_service_plan.api.id
  https_only          = true

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  site_config {
    always_on        = false
    app_command_line = "./TelemetryGateway.Api"
  }

  app_settings = {
    "ASPNETCORE_ENVIRONMENT" = "Production"
    "AZURE_CLIENT_ID"        = azurerm_user_assigned_identity.api.client_id
    "KeyVaultUri"            = "https://kv-tlgw-dev-01.vault.azure.net/"
  }
}

output "api_url" {
  value = "https://${azurerm_linux_web_app.api.default_hostname}"
}
