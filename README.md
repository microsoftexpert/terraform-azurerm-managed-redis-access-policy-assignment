# ☁️ Azure **Managed Redis Access Policy Assignment** Terraform Module

> Grants a Microsoft Entra principal data-plane access to a Managed Redis instance — full access, because that is the only
> access this resource can grant. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure&logoColor=white)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/1%20resource%20%2F%203%20inputs-2E7D32)](#)
[![Posture](https://img.shields.io/badge/grants--full--access-004578)](#)

---

## 🧩 Overview

- ⚙️ Creates one `azurerm_managed_redis_access_policy_assignment`, named `this`. Two arguments, and one of them becomes the
  ARM object's name.
- 🔴 **Every assignment grants FULL data access** — all commands on all keys. Microsoft: "If you omit `accessString`, the
  user receives full access (`+@all ~*`)", and this resource has no access-string argument at all.
- 🔴 **Microsoft Entra groups are not supported**, and a group's object ID is an identical-looking GUID — so nothing here
  can reject one.
- 🔑 **This is the mechanism that lets you turn access keys off.** It pairs directly with
  `terraform-azurerm-managed-redis`, where plan access *is* key access until the keys are gone.
- 🧾 **The object ID is the assignment's name**, so a principal holds at most one assignment per instance and re-granting
  is idempotent.
- 🔒 **Takes no credential and emits none** — unlike its parent module.

> 💡 **Why it matters:** this is a two-argument resource whose security consequence is the widest possible one. The
> interesting facts are all about what it *cannot* express.

---

## ❤️ Support this project

If this module saves you time, please consider supporting its continued development:

- ⭐ **Star** the repository on GitHub
- 🤝 **Connect** on LinkedIn: [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee**: [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

This DAG is **shared across the Managed Redis modules**, validated once per focus. What differs is which node is
highlighted and what its text carries: this focus names the full-access grant and the unsupported-groups trap, while the
parent focus names its grouped `default_database` and the geo-replication focus names the group-name rule.

```mermaid
flowchart TB
  RG["terraform-azurerm-resource-group"]
  MR["terraform-azurerm-managed-redis -- set access_keys_authentication_enabled to false and THIS module becomes how anyone gets in"]
  APA["terraform-azurerm-managed-redis-access-policy-assignment -- grants FULL data access: all commands, all keys. There is no least-privilege mode here"]
  GEO["terraform-azurerm-managed-redis-geo-replication -- declare it ONCE per group"]
  UAI["terraform-azurerm-user-assigned-identity -- pass its principal_id, NOT its id and NOT its client_id"]
  PE["terraform-azurerm-private-endpoint -- required, because the instance defaults to Disabled public access"]
  RC["terraform-azurerm-redis-cache -- Microsoft.Cache/redis, and RETIRING. Managed Redis is the migration target, but the ARM types differ so there is no in-place move"]
  GRP["an Entra GROUP -- NOT SUPPORTED, and a group object id is an identical-looking GUID so nothing can reject it"]

  RG -->|"name as resource_group_name"| MR
  MR -->|"id as managed_redis_id"| APA
  MR -->|"id as managed_redis_id"| GEO
  MR -->|"id as private_service_connection target"| PE
  UAI -->|"principal_id as object_id"| APA
  GRP -->|"accepted, then grants nothing usable"| APA
  RC -->|"migrate to, no in-place path"| MR

  style APA fill:#0078D4,stroke:#004578,color:#ffffff
  style MR fill:#004578,stroke:#00335c,color:#ffffff
  style RG fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style GEO fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style UAI fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style PE fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style RC fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style GRP fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
```

---

## 🧬 What this module builds

```mermaid
flowchart TB
  IN_ID["managed_redis_id -- the assignment is ALWAYS made on the default database; there is no database argument"]
  IN_OID["object_id -- a GUID, and it BECOMES the ARM child name, so one principal gets at most one assignment per instance"]
  IN_T["timeouts -- c/r/d only. Both arguments are force-new, so there is no update"]
  THIS["azurerm_managed_redis_access_policy_assignment.this"]
  ARM["the default database's accessPolicyAssignments collection -- the only allowed policy name is default"]
  OUT_ID["id then object_id then instance_name"]
  OUT_ACCESS["grants_full_data_access, least_privilege_requires_a_mechanism_this_resource_does_not_expose"]
  OUT_FLAG["entra_groups_are_not_supported_and_a_group_id_looks_identical, entra_authentication_must_be_in_use_on_the_instance, entra_authentication_requires_tls, one_assignment_per_principal_per_instance"]

  IN_ID --> THIS
  IN_OID --> THIS
  IN_T --> THIS
  THIS -->|"writes into"| ARM
  THIS --> OUT_ID
  THIS --> OUT_ACCESS
  THIS --> OUT_FLAG

  style THIS fill:#0078D4,stroke:#004578,color:#ffffff
  style ARM fill:#004578,stroke:#00335c,color:#ffffff
  style IN_ID fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style IN_OID fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style IN_T fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style OUT_ID fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style OUT_ACCESS fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
  style OUT_FLAG fill:#f2f4f7,stroke:#98a2b3,color:#1d2939
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_managed_redis_access_policy_assignment.this` | 1 | The keystone. Named by the principal it grants. |
| `timeouts` block | 0–1 | Three keys — both arguments are force-new. |
| The Managed Redis instance | 0 | **Not created here.** Consumed by `id`. |
| The access policy itself | 0 | **Not creatable.** Only `default` exists, and it means full access. |

---

## ✅ Provider / Versions

| Item | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None.** The caller configures the provider, its authentication, and its mandatory `features {}` block. |
| Module type | standalone |
| Keystone | `azurerm_managed_redis_access_policy_assignment.this` |

**Schema notes that bite**

- 🔴 **There is no access-policy or access-string argument.** Microsoft's own documentation for custom data access
  permissions says that omitting `accessString` grants `+@all ~*`, so this resource's only mode is full access. The
  supporting `Microsoft.Cache/redisEnterprise` reference confirms "the current only allowed name is `default`".
- 🔴 **There is no `name` argument, because the object ID is the name.** The import path is
  `.../databases/default/accessPolicyAssignments/<object-id>`.
- 🔴 **There is no database argument.** The provider states assignments "are created on the `default` database of the
  Managed Redis instance" — Managed Redis has exactly one.
- ⚠️ **Both arguments are force-new**, so there is no `update` timeout and this module's `timeouts` type has three keys.
  Both sibling Managed Redis modules have four, so a block copied from either **silently loses `update`** here.
- ⚠️ **The ARM type is `redisEnterprise`, not `redis`.** An `azurerm_redis_cache` ID is a different service with its own
  separate access-policy resources, and is rejected by name.
- ℹ️ **A managed identity has three identifiers and two of them are GUIDs.** This argument wants the **principal ID**.

---

## 🔑 Required Azure RBAC Roles / Permissions

| Principal | Permission | Scope | Why |
|---|---|---|---|
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/accessPolicyAssignments/write` | The instance | Create the assignment. |
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/accessPolicyAssignments/read` | The instance | Refresh and plan. |
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/accessPolicyAssignments/delete` | The instance | Destroy, and every change — both arguments are force-new. |
| The Terraform identity | `Microsoft.Cache/redisEnterprise/read` | The instance | Resolve the parent. |

> 🔴 **Whoever can write an assignment can grant unrestricted data access to any principal in the directory.** There is no
> narrower grant available through this resource, so the write permission here is equivalent to handing out the cache's
> full contents. Treat it as a privileged operation and review it as one.

> ℹ️ **Plan access here is genuinely read-only.** This resource holds no key, password or token. Worth stating because it
> does **not** hold for `terraform-azurerm-managed-redis`, where the default database's access keys are computed,
> schema-sensitive attributes Terraform must read — which is precisely the exposure this module exists to remove.

---

## Azure Prerequisites

- **`Microsoft.Cache` registered** on the subscription.
- **An existing Managed Redis instance.**
- **Microsoft Entra authentication in use on that instance** — that is `default_database.access_keys_authentication_enabled
  = false`, an argument on the other resource. `terraform-azurerm-managed-redis` already defaults it to `false`.
- **TLS.** Microsoft: "Microsoft Entra authentication is supported for SSL connections only." The parent module already
  defaults `client_protocol` to `Encrypted`.
- **The principal's object ID** — a user, service principal or managed identity. **Not a group.**
- **A plan for the connection blip.** Turning access keys off "terminates all existing client connections regardless of
  authentication method", so sequence that switch with the grants.

---

## 📁 Module Structure

```text
terraform-azurerm-managed-redis-access-policy-assignment/
├── providers.tf     # required_version >= 1.12.0; azurerm ~> 4.0. No provider block.
├── variables.tf     # 3 typed inputs, 5 validations.
├── main.tf          # One keystone `this`; a dynamic timeouts block; the instance ID parsed in locals.
├── outputs.tf       # id first, then the parsed instance, then the constants for what cannot be expressed.
├── README.md        # This document.
├── SCOPE.md         # The cross-module contract.
├── LICENSE          # MIT.
└── .gitignore       # The canonical library ignore file.
```

---

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "cache_access_app" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id
  object_id        = var.app_identity_principal_id
}
```

Two arguments. Read the full-access note before deciding who gets one.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `managed_redis_id` | Managed Redis Resource ID | `terraform-azurerm-managed-redis` → `id` |
| `object_id` | Entra object ID (GUID) | `terraform-azurerm-user-assigned-identity` → `principal_id` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Assignment Resource ID | Audit; its last segment is the object ID |
| `object_id` | The principal granted access | **Access reviews** — deliberately emitted |
| `instance_name` | The instance's name, parsed | Readable audit |
| `grants_full_data_access` | Constant `true` | **Read this one** |
| `entra_groups_are_not_supported_and_a_group_id_looks_identical` | Constant `true` | Composition review |

---

## 📚 Example Library

The examples below reference existing resources by ID or name rather than creating them; this module owns only
its own resource. Those references are declared inputs:

```hcl
variable "app_identity_principal_id" {
  description = "principal id of an existing app identity that these examples reference but do not create."
  type        = string
}

variable "reporting_identity_principal_id" {
  description = "principal id of an existing reporting identity that these examples reference but do not create."
  type        = string
}
```

<details><summary><strong>1 · Granting an application's managed identity</strong></summary>

```hcl
module "cache_access_app" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id
  object_id        = var.app_identity_principal_id
}
```

> 🔴 **This grants all Redis commands on all keys.** Not "read/write on the app's keys" — everything, including
> `FLUSHALL` and `CONFIG`. See example 4 for why there is no narrower option here.

> ⚠️ **Pass `principal_id`, not `id` and not `client_id`.** A user-assigned identity has all three, two of them GUIDs. The
> module rejects a Resource ID by name but cannot tell a client ID from a principal ID — both are bare GUIDs.

</details>

<details><summary><strong>2 · Turning access keys off, which is the point</strong></summary>

```hcl
module "cache" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis.git?ref=v1.0.0"

  name                = "redis-orders-prod"
  resource_group_name = module.cache_rg.name
  location            = "eastus2"
  sku_name            = "Balanced_B3"

  default_database = {
    # The provider already defaults this to false. Stated here to make the pairing explicit.
    access_keys_authentication_enabled = false
  }
}

module "cache_access_app" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id
  object_id        = var.app_identity_principal_id
}
```

> ✅ **This is the pair that makes the parent module's recommendation real.** `terraform-azurerm-managed-redis` emits
> `plan_access_is_credential_access` because its computed access keys are schema-sensitive attributes Terraform must read.
> With keys off and grants here, there is no shared secret to steal from a state file.

> ⚠️ **Sequence the switch.** Microsoft: turning access keys off "terminates all existing client connections regardless of
> authentication method". Create the grants first, then flip the keys off, and expect a reconnect.

</details>

<details><summary><strong>3 · One grant per principal, with `for_each`</strong></summary>

```hcl
module "cache_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  for_each = {
    orders_api    = module.orders_api_identity.principal_id
    reporting_job = var.reporting_identity_principal_id
  }

  managed_redis_id = module.cache.id
  object_id        = each.value
}
```

> ✅ **Key by principal, and revocation becomes deleting a map entry.** Both arguments are force-new, so there is no
> in-place move from one principal to another — which is the correct behaviour for a grant.

> 🔴 **The ARM child name is the object ID**, so a principal can hold at most one assignment per instance. Keying by
> principal makes a duplicate structurally impossible; keying by anything else does not. See
> `one_assignment_per_principal_per_instance`.

</details>

<details><summary><strong>4 · The least-privilege grant this module cannot make</strong></summary>

Managed Redis does support scoped access — a custom data access policy carrying a Redis ACL string such as `+@read ~*` for
read-only, or `+@read +set ~Az*` to confine a principal to keys with a prefix. None of that is reachable from this
resource: the provider's schema has no access-string argument, so there is nothing for a module to pass through.

A scoped grant therefore has to be made through an ARM template, the REST API or the portal, and it will not appear in this
module's state.

> 🔴 **And that out-of-band grant collides with this module.** The ARM child name is the object ID, so an assignment made
> elsewhere for the same principal is **the same object** this resource manages. Each will overwrite the other, and neither
> reports drift reliably. Pick one mechanism per principal.

> ℹ️ **`least_privilege_requires_a_mechanism_this_resource_does_not_expose` exists to say this once, in a machine-readable
> place**, rather than leaving it as folklore. Microsoft also notes an invalid ACL string makes the assignment land in a
> `Failed` provisioning state — another reason the scoped path wants its own tooling.

</details>

<details><summary><strong>5 · The Entra group that will not work</strong></summary>

```hcl
module "cache_access_team" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id

  # This must be a USER, SERVICE PRINCIPAL or MANAGED IDENTITY object ID.
  object_id = "3f1c8a2e-9b47-4d15-8e6a-2c7f4b91d0a3"
}
```

> 🔴 **Microsoft: "Microsoft Entra groups aren't supported, so add individual users or service principals to the Redis users
> list."** A group's object ID is a GUID of exactly the same shape as a user's, so **no validation can tell them apart** —
> this module accepts a group ID and Azure grants nothing usable from it. The failure surfaces in the application at
> authentication time, not at plan or apply.

> ⚠️ **The operational cost is the real point.** An access model built on groups has to be flattened into individual
> principals here, and re-flattened whenever membership changes. Prefer a small number of service principals or managed
> identities over per-user grants — that is the shape this resource actually supports.

</details>

<details><summary><strong>6 · Granting a human user</strong></summary>

```hcl
data "azuread_user" "oncall" {
  user_principal_name = "oncall@example.com"
}

module "cache_access_oncall" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id
  object_id        = data.azuread_user.oncall.object_id
}
```

> ⚠️ **`object_id` is a GUID, not a UPN.** `"oncall@example.com"` is rejected with that said. The `azuread` provider's data
> source resolves it — note that provider is the caller's to configure, not this module's.

> 🔴 **A human granted here has full access, including destructive commands.** For standing human access that is rarely
> right; prefer a scoped custom policy (example 4) or a break-glass grant created and destroyed around an incident.

</details>

<details><summary><strong>7 · Revoking access</strong></summary>

```hcl
module "cache_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  for_each = {
    orders_api = module.orders_api_identity.principal_id
    # reporting_job removed -- deleting the entry revokes the grant.
  }

  managed_redis_id = module.cache.id
  object_id        = each.value
}
```

> ✅ **Revocation is a destroy, not an update**, because both arguments are force-new. `revoking_is_a_destroy_not_an_update`
> says so, and it is why a `for_each` keyed by principal is the right shape.

> ⚠️ **Revoking does not disconnect an already-connected client immediately.** An Entra token already issued remains valid
> until it expires; the grant governs new authentications. Plan a rotation window if the revocation is urgent.

</details>

<details><summary><strong>8 · Asserting the posture in a `check` block</strong></summary>

```hcl
module "cache_access_app" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id
  object_id        = var.app_identity_principal_id
}

check "cache_access_is_understood" {
  assert {
    condition     = module.cache.access_keys_authentication_enabled == false
    error_message = "Access keys are still enabled, so this Entra grant is not the only way in."
  }

  assert {
    condition     = module.cache.traffic_is_encrypted_in_transit
    error_message = "Entra authentication requires TLS, and this instance accepts plaintext."
  }
}
```

> ✅ **Both assertions are about the OTHER module**, because both prerequisites live there. This module emits
> `entra_authentication_must_be_in_use_on_the_instance` and `entra_authentication_requires_tls` as constants so a reader
> knows to write these checks — but the values they check are the parent's.

</details>

<details><summary><strong>9 · The grant that quietly does nothing</strong></summary>

```hcl
module "cache_keys_still_on" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis.git?ref=v1.0.0"

  name                = "redis-legacy"
  resource_group_name = module.cache_rg.name
  location            = "eastus2"
  sku_name            = "Balanced_B3"

  default_database = {
    access_keys_authentication_enabled = true
  }
}

module "cache_access_pointless" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache_keys_still_on.id
  object_id        = var.app_identity_principal_id
}
```

> 🔴 **This applies cleanly and achieves nothing anyone will notice.** The assignment exists; clients keep using keys.
> Nothing here can see the other resource's `access_keys_authentication_enabled`, so there is no validation to write —
> `entra_authentication_must_be_in_use_on_the_instance` carries a failure-timing table whose drift and Azure-error rows both
> read **Never**.

> ✅ **The `check` block in example 8 is the defence**, because a composition can see both modules where neither module can
> see the other.

</details>

<details><summary><strong>10 · Custom timeouts — three keys, not four</strong></summary>

```hcl
module "cache_access_app" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  managed_redis_id = module.cache.id
  object_id        = var.app_identity_principal_id

  timeouts = {
    create = "45m"
    read   = "10m"
    delete = "45m"
  }
}
```

> 🔴 **There is no `update` key on this type**, because both arguments are force-new. Both sibling Managed Redis modules
> have all four, so a `timeouts` block copied from either one **silently loses `update`** — object-type conversion discards
> extra attributes with no error at all.

</details>

<details><summary><strong>11 · What the ID tells an auditor</strong></summary>

```hcl
module "cache_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  for_each = {
    orders_api    = module.orders_api_identity.principal_id
    reporting_job = var.reporting_identity_principal_id
  }

  managed_redis_id = module.cache.id
  object_id        = each.value
}

output "cache_data_plane_grants" {
  value = {
    for k, m in module.cache_access : k => {
      principal      = m.object_id
      instance       = m.instance_name
      grants_full    = m.grants_full_data_access
      assignment_id  = m.id
    }
  }
}
```

> ✅ **`object_id` is deliberately emitted**, which is unusual for this library — elsewhere it reports presence rather than
> echoing a directory identifier. Here the object ID *is* the grant's content: an access review that cannot see which
> principal was granted access cannot review anything. It is an identifier, not a credential.

> ℹ️ **The assignment ID's last segment is the object ID**, so an ARM-level audit of `accessPolicyAssignments` reads as a
> list of principals — which is exactly what you want from it.

</details>

<details><summary><strong>12 · 🏗️ End-to-end composition</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

module "cache_rg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-cache-prod"
  location = "eastus2"

  tags = {
    environment = "prod"
    workload    = "cache"
  }
}

module "cache_vnet" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-virtual-network.git?ref=v1.0.0"

  name                = "vnet-cache-prod"
  resource_group_name = module.cache_rg.name
  location            = module.cache_rg.location
  address_space       = ["10.60.0.0/16"]

  subnets = {
    "snet-data" = {
      address_prefixes = ["10.60.1.0/24"]
    }
  }
}

module "orders_api_identity" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-user-assigned-identity.git?ref=v1.0.0"

  name                = "uai-orders-api"
  resource_group_name = module.cache_rg.name
  location            = module.cache_rg.location
}

module "cache" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis.git?ref=v1.0.0"

  name                = "redis-orders-prod"
  resource_group_name = module.cache_rg.name
  location            = module.cache_rg.location
  sku_name            = "Balanced_B3"

  default_database = {
    # No shared secret to leak, which is what makes the grants below the only way in.
    access_keys_authentication_enabled = false
  }

  tags = {
    environment = "prod"
  }
}

module "cache_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-private-endpoint.git?ref=v1.0.0"

  name                = "pe-redis-orders"
  resource_group_name = module.cache_rg.name
  location            = module.cache_rg.location
  subnet_id           = module.cache_vnet.subnet_ids["snet-data"]

  private_service_connection = {
    name                           = "psc-redis-orders"
    private_connection_resource_id = module.cache.id
    subresource_names              = ["redisEnterprise"]
    is_manual_connection           = false
  }
}

# One grant per principal. Every one of these is FULL data access.
module "cache_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"

  for_each = {
    orders_api = module.orders_api_identity.principal_id
  }

  managed_redis_id = module.cache.id
  object_id        = each.value
}

# The composition's own output carries what no single module can enforce.
output "cache_access_posture" {
  value = {
    # Every grant is unrestricted -- there is no narrower option through this resource.
    all_grants_are_full_access = module.cache_access["orders_api"].grants_full_data_access

    # A group id would have been accepted and would grant nothing. Only the composition knows these are identities.
    groups_would_be_accepted_silently = module.cache_access["orders_api"].entra_groups_are_not_supported_and_a_group_id_looks_identical

    # The prerequisites live on the instance, which this composition can see and the grant module cannot.
    keys_are_off  = module.cache.access_keys_authentication_enabled
    tls_enforced  = module.cache.traffic_is_encrypted_in_transit

    granted_principals = [for k, m in module.cache_access : m.object_id]
  }
}

check "cache_entra_only" {
  assert {
    condition     = module.cache.access_keys_authentication_enabled == false
    error_message = "Access keys are enabled, so the Entra grants are not the only way into redis-orders-prod."
  }

  assert {
    condition     = module.cache.traffic_is_encrypted_in_transit
    error_message = "Entra authentication requires TLS, and redis-orders-prod accepts plaintext."
  }
}
```

> 💡 **Order comes from references alone** — the instance from the resource group, the grant from both the instance `id` and
> the identity's `principal_id`. No `depends_on` anywhere.

> 🔴 **The two prerequisites are asserted in the composition, not in the module**, because a module can only see its own
> inputs. That split is the whole reason both facts are emitted as constants.

> ⚠️ **`module.cache_rg` is referenced for `name` and `location` only.** The resource-group module takes `tags` as an input
> and emits none.

</details>

---

## 📥 Inputs

**Required (2)** — `managed_redis_id`, `object_id`.

**Universal tail (1)** — `timeouts`, three keys. **There is no `tags` input**, because the resource exposes no `tags`
attribute — tag the instance instead.

<details><summary><strong>Full input schemas</strong></summary>

| Name | Type | Default | Required |
|---|---|---|---|
| `managed_redis_id` | `string` | — | ✅ |
| `object_id` | `string` | — | ✅ |
| `timeouts` | `object({ create = optional(string), read = optional(string), delete = optional(string) })` | `null` | — |

```hcl
# managed_redis_id:
#   /subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Cache/redisEnterprise/<name>
#   Anchored at both ends, so the /databases/default child path is rejected too.
#
# object_id:
#   A bare GUID -- a USER, SERVICE PRINCIPAL or MANAGED IDENTITY principal id.
#   NOT a UPN, NOT a Resource ID, and NOT a group (which cannot be detected).
```

**5 validations**, all proven to fire: the anchored instance-ID shape, and on `object_id` the empty check, the GUID shape
and the pasted-Resource-ID rejection, plus the `timeouts` duration format.

**Nothing is grouped here** — two arguments, no rule spanning them. See the SCOPE.

</details>

---

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Assignment Resource ID | Emitted first; last segment is the object ID |
| `managed_redis_id` | The instance, echoed | Assertions |
| `instance_name` / `resource_group_name` / `subscription_id` | Parsed from the instance ID | Readable audit |
| `object_id` | The principal granted access | **Deliberately emitted** — it is the grant's content |
| `grants_full_data_access` | Constant `true` | **The headline fact** |
| `least_privilege_requires_a_mechanism_this_resource_does_not_expose` | Constant `true` | ARM/REST/portal only |
| `entra_groups_are_not_supported_and_a_group_id_looks_identical` | Constant `true` | Unenforceable |
| `entra_authentication_must_be_in_use_on_the_instance` | Constant `true` | Failure table with two Never rows |
| `disabling_access_keys_terminates_every_open_connection` | Constant `true` | Sequence the switch |
| `entra_authentication_requires_tls` | Constant `true` | The parent reports the setting |
| `one_assignment_per_principal_per_instance` | Constant `true` | The object ID is the name |
| `revoking_is_a_destroy_not_an_update` | Constant `true` | Both arguments force-new |
| `accepts_no_credential` | Constant `true` | Contrast with the parent |

**No output is a secret.** `object_id` is a directory identifier and is emitted on purpose; the SCOPE explains why that
differs from this library's usual practice.

---

## 🧠 Architecture Notes

**The headline is what this resource cannot express.** It has no access-policy argument and no access string, and Microsoft
documents that omitting an access string grants `+@all ~*` — every command on every key. The supporting
`Microsoft.Cache/redisEnterprise` reference confirms the only allowed policy name is `default`. So this module has exactly
one mode, and it is the widest one. That is not a default to flip; the argument does not exist. Least privilege on Managed
Redis is real and reachable — a custom policy carrying an ACL string — but only through an ARM template, the REST API or the
portal, and such a grant will not be in this module's state. Worse, it collides: the ARM child name is the object ID, so an
out-of-band scoped assignment for the same principal is the *same object* this resource manages.

**Three prerequisites live on the other resource, so all three are reported rather than validated.** The instance must
accept Entra authentication (`access_keys_authentication_enabled = false`), must accept TLS (`client_protocol =
"Encrypted"`), and turning the keys off terminates every open connection. None of those is an input here, so there is no
validation to write — only constants, and a `check` block in the composition, which can see both modules where neither
module can see the other. The failure timing is the reason it matters: a grant against a key-only instance applies cleanly,
reports no drift, produces no Azure error, and is discovered by an application failing to authenticate.

**Entra groups are the one prohibition with no detectable shape.** Microsoft states groups are unsupported, and a group's
object ID is a GUID indistinguishable from a user's. Contrast the storage-endpoint rejection elsewhere in this library,
where a platform prohibition *did* have a recognisable value shape and could be promoted to a parse-time error. Here it
cannot, so it is reported — along with the operational consequence, which is that a group-based access model has to be
flattened into individual principals and re-flattened as membership changes.

**The object ID is the resource's name, and that shapes the module's ergonomics.** A principal holds at most one assignment
per instance, so re-granting is idempotent and there is nothing to key by except the principal. Both arguments being
force-new then makes revocation a destroy — which is correct for a grant, and makes `for_each` keyed by principal the
natural shape, with removal from the map as the revocation gesture.

**This module is the counterpart to a credential exposure in its own parent.**
`terraform-azurerm-managed-redis` emits `plan_access_is_credential_access` because the default database's two access keys
are computed, schema-sensitive attributes Terraform must read to refresh. This module is how those keys stop mattering. That
is why the two READMEs cross-reference each other rather than each describing half the story.

**Segment arithmetic.** The instance ID is nine segments, so the name is `length - 1` and the resource group is index 4 —
written in a comment, because an off-by-one yields the literal `redisEnterprise`, which formats and validates perfectly.

---

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| **Both arguments are required** | **There is no empty call to harden**, and no enum to flip | — |
| Scope of the grant | **Cannot be narrowed.** Full data access is the only mode this resource offers — stated, not implied | — |
| A pasted Resource ID in `object_id` | Rejected | — |
| A UPN in `object_id` | Rejected, with the `az` command that resolves it | — |
| An `azurerm_redis_cache` ID | Rejected by name — a different ARM type with its own access-policy resources | — |
| The `/databases/default` child path | Rejected — the regex is anchored at both ends | — |
| An Entra group | **Cannot be rejected.** A group ID is an identical GUID; reported instead | — |
| Credentials | None accepted, none emitted | — |
| The principal granted | **Emitted on purpose** — an access review needs it | — |

> ⚠️ **This module's purpose is to widen access, and that is worth saying plainly.** No configuration of it is more
> restrictive than another, so the only lever is *who* gets a grant and *how few*. The honest framing is the smallest set of
> service principals the workload needs.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module by tag, never by branch:

```hcl
source = "git::https://github.com/microsoftexpert/terraform-azurerm-managed-redis-access-policy-assignment.git?ref=v1.0.0"
```

Authored and verified **plan-only**. No cloud apply happens during authoring or review; a human applies from CI.

---

## 🧪 Testing

| Gate | What it proves | What it does not |
|---|---|---|
| `terraform init -backend=false` | The provider constraint resolves | Nothing about Azure |
| `terraform validate` | HCL parses; types line up; validations are *declared* | It does **not** run root-module variable validations from a calling configuration |
| `terraform fmt -check` | Canonical formatting | Nothing semantic |
| `terraform console` with a `.tfvars` file | **The real offline harness.** All 5 validations proven to fire, by line number | Nothing needing an Azure API call |
| `terraform plan` | Provider-level validation | Requires credentials; not run here |
| Apply | Whether the principal is a group, and whether the instance accepts Entra authentication | — |

All 5 validations were proven individually **by line number** — Terraform hard-wraps messages, so grepping for a phrase
silently matches nothing. Two overlaps are by construction and are stated rather than contrived around: a whitespace-only
`object_id` trips both the empty check and the GUID shape, and a pasted Resource ID trips both the GUID shape and the
dedicated slash message.

Derived locals were printed against both a lower-case and an upper-case object ID, confirming the nine-segment arithmetic
yields the instance name rather than the literal `redisEnterprise`.

---

## 💬 Example Output

```text
Outputs:

accepts_no_credential = true
disabling_access_keys_terminates_every_open_connection = true
entra_authentication_must_be_in_use_on_the_instance = true
entra_authentication_requires_tls = true
entra_groups_are_not_supported_and_a_group_id_looks_identical = true
grants_full_data_access = true
id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-cache-prod/providers/Microsoft.Cache/redisEnterprise/redis-orders-prod/databases/default/accessPolicyAssignments/3f1c8a2e-9b47-4d15-8e6a-2c7f4b91d0a3"
instance_name = "redis-orders-prod"
least_privilege_requires_a_mechanism_this_resource_does_not_expose = true
managed_redis_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-cache-prod/providers/Microsoft.Cache/redisEnterprise/redis-orders-prod"
object_id = "3f1c8a2e-9b47-4d15-8e6a-2c7f4b91d0a3"
one_assignment_per_principal_per_instance = true
resource_group_name = "rg-cache-prod"
revoking_is_a_destroy_not_an_update = true
subscription_id = "00000000-0000-0000-0000-000000000000"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| The principal has far more access than intended | This resource grants `+@all ~*` and offers nothing narrower. | Use a custom data access policy through ARM/REST/portal, and manage that principal there instead. |
| `object_id must be a GUID` | A user principal name was passed. | `az ad user show --id <upn> --query id`, or the `azuread` provider's data source. |
| `object_id contains "/"` | A user-assigned identity's `id` was passed. | Pass its `principal_id`. Note `client_id` is also a GUID and is still wrong. |
| The grant applied but the application cannot authenticate | The principal is an Entra **group**, which is unsupported and undetectable here. | Grant individual users, service principals or managed identities. |
| The grant applied and clients still use keys | `access_keys_authentication_enabled` is still `true` on the instance. Nothing here can see it. | Set it to `false` on `terraform-azurerm-managed-redis`, and expect connections to drop when you do. |
| Authentication fails over a plaintext connection | Entra authentication is TLS-only. | Leave `client_protocol` at `Encrypted` on the instance. |
| `must be a Managed Redis Resource ID ending .../redisEnterprise/<name>` | An `azurerm_redis_cache` ID, or the `/databases/default` child path. | Pass `module.<redis>.id`. |
| Terraform wants to replace the assignment after an `object_id` change | Both arguments are force-new. | Expected — a grant moves by being destroyed and recreated. |
| Two configurations keep overwriting one grant | An out-of-band assignment exists for the same principal; the object ID is the ARM name, so they are one object. | Manage each principal through one mechanism only. |
| `timeouts` shows no `update` behaviour | This resource has none. | Use the three-key shape. |

---

## 🔗 Related Docs

- Provider resource: [`azurerm_managed_redis_access_policy_assignment`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/managed_redis_access_policy_assignment)
- Platform: [Use Microsoft Entra ID for cache authentication with Azure Managed Redis](https://learn.microsoft.com/azure/redis/entra-for-authentication)
- Platform: [Configure custom data access permissions](https://learn.microsoft.com/azure/redis/configure-access-permissions) — the access-string mechanism this resource cannot reach, and the `+@all ~*` default
- Platform: [Secure your Azure Managed Redis deployment](https://learn.microsoft.com/azure/redis/secure-azure-managed-redis) — the unsupported-groups statement and the connection-termination warning
- Siblings: `terraform-azurerm-managed-redis` (the instance; where the keys, TLS and Entra switch live), `terraform-azurerm-managed-redis-geo-replication`, `terraform-azurerm-user-assigned-identity`, `terraform-azurerm-private-endpoint`, `terraform-azurerm-redis-cache-access-policy` (the retiring Azure Cache for Redis equivalent, which does support custom policies)
- This module's `SCOPE.md`

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
