# Security & Role-Based Access Control (RBAC) Matrix

This document defines the identity plane, application-level permissions, and Azure resource-level RBAC policies for the **Secure Multi-Tenant Telemetry & Compliance Gateway**.

---

## 1. Identity Architecture Overview

* **Identity Provider (IdP):** Microsoft Entra ID (dedicated free tenant, decoupled from the Azure resource subscription).
* **Authentication Flow:** OAuth 2.0 / OpenID Connect with JWT Bearer tokens validated by the ASP.NET Core Web API (`telemetry-compliance-gateway-api`).
* **Secrets Management:** Azure Key Vault (`kv-tlgw-dev-01`) configured with **Azure RBAC** (legacy Vault Access Policies disabled). No secrets or connection strings are stored in source control or Terraform state.

---

## 2. Application-Level RBAC (Microsoft Entra ID App Roles)

Roles are defined on the `telemetry-compliance-gateway-api` App Registration and emitted in the `roles` claim of incoming JWTs.

| App Role Value | Display Name | Member Type | Assigned Principal(s) | Allowed Operations / Scope |
| :--- | :--- | :--- | :--- | :--- |
| **`Tenant.Admin`** | Tenant Admin | Users/Groups | `Admin Tenant A` (`admin.tenanta`) | Full tenant configuration, device registration, telemetry read/write, and compliance audit log access (scoped to assigned `TenantId` via SQL RLS). |
| **`Data.Viewer`** | Data Viewer | Users/Groups | `Viewer Tenant B` (`viewer.tenantb`) | Read-only access to sanitized telemetry data and analytics dashboards (scoped to assigned `TenantId` via SQL RLS). No write or admin access. |
| **`Device.Ingest`** | Device Ingest | Applications | `telemetry-iot-simulator` (Service Principal) | Machine-to-machine (`client_credentials` flow) write-only access to the telemetry ingestion endpoint (`POST /api/telemetry`). |

---

## 3. Infrastructure-Level RBAC (Azure Control & Data Plane)

Least-privilege Azure RBAC assignments enforced via Terraform (`infra/main.tf`) and Azure CLI.

| Azure Resource | Principal | Principal Type | Azure RBAC Role | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **`kv-tlgw-dev-01`** | `id-tlgw-dev-api` | User-Assigned Managed Identity | **Key Vault Secrets User** | Read-only runtime access to fetch secrets (`Entra--TenantId`, `Entra--ClientId`, `Sql--ConnectionString`) without hardcoded credentials. |
| **`kv-tlgw-dev-01`** | Project Administrator | User | **Key Vault Secrets Officer** | Create, rotate, and manage secret values via Azure CLI outside of Terraform state. |
| **`sttfstatetlgwcs26`** | Project Administrator | User | **Storage Blob Data Contributor** | Read/write access to the `tfstate` blob container for Terraform remote state locking using Entra ID auth (`use_azuread_auth = true`). |

---

## 4. Managed Secrets Inventory (`kv-tlgw-dev-01`)

ASP.NET Core automatically maps double hyphens (`--`) in Key Vault secret names to hierarchical `IConfiguration` keys (`:`).

| Key Vault Secret Name | ASP.NET Core Config Key | Description |
| :--- | :--- | :--- |
| `Entra--TenantId` | `Entra:TenantId` | Entra ID Directory (Tenant) ID for JWT issuer validation. |
| `Entra--ClientId` | `Entra:ClientId` | Application (Client) ID of `telemetry-compliance-gateway-api` for JWT audience validation. |
| `Sql--ConnectionString` | `Sql:ConnectionString` | Azure SQL Database connection string (populated on Day 3). |
