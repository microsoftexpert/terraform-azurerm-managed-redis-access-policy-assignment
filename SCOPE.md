# SCOPE — `terraform-azurerm-managed-redis-access-policy-assignment`

## Design intent

Grants one Entra ID principal data-plane access to one Azure Managed Redis instance. This is the mechanism that makes
`access_keys_authentication_enabled = false` on the parent instance a usable configuration rather than a lockout: with
access keys off, an assignment is the only way anything reaches the data. The module is deliberately one resource with two
inputs, because the resource itself has only two arguments and neither belongs in a group with the other.

## In scope

| Resource | Cardinality |
|---|---|
| `azurerm_managed_redis_access_policy_assignment.this` | single |

## Out of scope / consumed by id

| Not created here | Owned by |
|---|---|
| The Managed Redis instance | `terraform-azurerm-managed-redis` |
| The `default` database the assignment lands on | Created with the instance; **this resource hardcodes it** |
| The Entra ID principal (user, service principal, or managed identity) | Entra ID — `terraform-azurerm-user-assigned-identity` for the managed-identity case |
| The access policy itself | **Azure.** There is no policy resource and no policy-name argument on the Managed Redis side |

## Consumes

| Input | Type | Source module |
|---|---|---|
| `managed_redis_id` | Resource ID, anchored to `Microsoft.Cache/redisEnterprise/<name>` | `terraform-azurerm-managed-redis` → `id` |
| `object_id` | Entra ID object ID (GUID) | `terraform-azurerm-user-assigned-identity` → `principal_id`, or a data source |

## 🔑 Required Azure RBAC Roles / Permissions

| Principal | Permission | Scope | Why |
|---|---|---|---|
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/accessPolicyAssignments/write` | The instance | Create the assignment |
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/accessPolicyAssignments/read` | The assignment | Refresh and plan |
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/accessPolicyAssignments/delete` | The assignment | Destroy — **which revokes the access** |
| The Terraform identity | `Microsoft.Cache/redisEnterprise/databases/read` | The instance | Reach the `default` database the assignment is created on |

Least privilege for the Terraform identity is a custom role carrying those four operations at the instance's scope.
`Redis Cache Contributor` covers them and considerably more.

**Plan access on this module is read-only in the useful sense.** The resource has no computed secret-bearing attribute, so
a refresh does not retrieve key material — unlike several resources elsewhere in this library where reading the resource
means reading its keys. That is a per-resource fact and is re-derived per resource, never inherited from a family.

**But note whose access is being granted.** The Terraform identity needs only the four control-plane operations above; the
`object_id` it names receives data-plane access to the Redis instance. Whoever can edit this configuration can grant that
access to any principal, and no Azure role on the Terraform identity narrows *which* principal.

## Azure Prerequisites

- **An existing Azure Managed Redis instance** (`Microsoft.Cache/redisEnterprise`), not an Azure Cache for Redis
  (`Microsoft.Cache/Redis`) — the two are different ARM types and the input regex rejects the wrong one by name.
- **Entra ID authentication in use on the instance.** An assignment is created regardless; whether it *achieves* anything
  depends on the instance accepting Entra ID authentication. The module cannot see that from an ID, so it is reported.
- **An Entra ID principal that already exists**, identified by its object ID. Not a UPN, not a display name, not an
  application (client) ID.
- **A user or service principal, not a group.** Microsoft's Managed Redis documentation states that Entra ID groups are not
  supported for data access. A group's object ID is a GUID indistinguishable from a principal's, so this is unenforceable
  and reported.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | The assignment's Resource ID | Audit, import |
| `managed_redis_id` | The instance the grant is on | Composition wiring |
| `object_id` | The principal granted access | **Deliberately emitted** — it *is* the grant's content |
| `managed_redis_name` / `managed_redis_resource_group_name` / `managed_redis_subscription_id` | Parsed from the instance ID | Composition checks |
| `database_name` | Constant `"default"` | Documenting the hardcoded target |
| `grants_full_data_access` | Constant `true` | Compliance review |
| `least_privilege_requires_a_mechanism_this_resource_does_not_expose` | Constant `true` | Compliance review |
| `entra_groups_are_not_supported_and_a_group_id_looks_identical` | Constant `true` | Failure-mode documentation |
| `entra_authentication_must_be_in_use_on_the_instance` | Constant `true` | Failure-mode documentation |
| `one_assignment_per_principal_per_instance` | Constant `true` | Composition design |
| `revoking_is_a_destroy_not_an_update` | Constant `true` | Runbook |

**`object_id` is emitted, against this library's usual practice of not re-emitting an identity input.** The reasoning is
that here it is not incidental metadata — it is the entire substance of what the resource does, and a composition needs to
be able to assert over the set of principals it granted. It is not a secret: an object ID identifies a principal, it does
not authenticate one.

## Provider gotchas

- **Both arguments are force-new**, so every change is a destroy-and-create. There is no such thing as updating an
  assignment. (Provider documentation; the binary schema carries no force-new marker.)
- **There is no `name` argument at all.** The ARM child name *is* the object ID — the import path is
  `/subscriptions/.../Microsoft.Cache/redisEnterprise/<cluster>/databases/default/accessPolicyAssignments/<GUID>`. That is
  why one principal can hold at most one assignment per instance: a second declaration for the same pair would collide on
  the same ARM object. (Provider documentation's Import section.)
- **The `default` database is hardcoded by the provider**, not exposed: "Access Policy Assignments are created on the
  `default` database of the Managed Redis instance." So the resource has no database argument and the module invents none.
- **There is no access-policy-name argument either**, which is the substantive difference from the Azure Cache for Redis
  side. There, `azurerm_redis_cache_access_policy` creates a custom policy with an explicit permissions string and
  `azurerm_redis_cache_access_policy_assignment` binds a principal to it by name. On Managed Redis there is only the
  assignment, so **which** policy is granted is not a choice — and Microsoft's documentation describes the built-in default
  access policy as granting full permissions to all keys and commands.
- **`timeouts` carries `create`, `read` and `delete` but no `update`** — consistent with both arguments being force-new,
  and the variable's type matches the schema exactly rather than carrying an `update` key the resource has no place for.
- **The resource has no `location`, no `resource_group_name` and no `tags`.** It is a child record identified entirely by
  its parent's ID and its own name.

## Design decisions

- **The module groups nothing.** Both arguments are required, both are force-new, and neither constrains the other — there
  is no shared rule for a grouping object to carry, and no optional field for one to default. Grouping them into a single
  `assignment` object would add a level of nesting for the sake of symmetry with modules whose groups earn their keep.
- **The instance-ID regex is anchored to `Microsoft.Cache/redisEnterprise/<name>` with a terminating `$`**, reusing the
  check written for this suite's geo-replication module. Anchoring matters in both directions: without the terminator, a
  child ID under the same instance passes; without the type segment, an Azure Cache for Redis ID passes. The error message
  names the sibling module by name when it detects the wrong Redis product.
- **`object_id` is checked for the probable mistake rather than for correctness.** A GUID's format is checkable; whether it
  belongs to a principal that exists, or to a group rather than a user, is not. So the module rejects what it can
  recognise — a UPN or email address, a Resource ID, and a non-GUID string — and reports the rest.
- **The full-access consequence is emitted as a constant rather than left in prose.** A caller reading the plan sees a
  resource with two innocuous-looking arguments; nothing in the plan says the grant is unscoped. That invisibility is
  exactly what this library's constant outputs are for.
- **Two failure modes are named as constants with "Never" outcomes**: an assignment for a group's object ID, and an
  assignment on an instance where Entra ID authentication is not in use. Both apply cleanly, produce no error, and never
  work — which is the worst shape a misconfiguration can take.
