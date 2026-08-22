output "id" {
  description = "The assignment's Resource ID: `.../Microsoft.Cache/redisEnterprise/<cluster>/databases/default/accessPolicyAssignments/<object-id>`. Emitted first. Note the last segment IS the object ID -- the principal is the assignment's name."
  value       = azurerm_managed_redis_access_policy_assignment.this.id
}

output "managed_redis_id" {
  description = "The Resource ID of the instance the grant was made on, echoed back so a composition can assert the assignment landed on the intended instance."
  value       = azurerm_managed_redis_access_policy_assignment.this.managed_redis_id
}

output "instance_name" {
  description = "The Managed Redis instance's name, parsed from its Resource ID. Easier to read in a plan or an access review than the full ARM path."
  value       = local.instance_name
}

output "resource_group_name" {
  description = "The resource group holding the instance, parsed from its Resource ID. This resource has no `resource_group_name` argument of its own."
  value       = local.resource_group_name
}

output "subscription_id" {
  description = "The subscription holding the instance, parsed from its Resource ID."
  value       = local.subscription_id
}

output "object_id" {
  description = <<-EOT
    The Entra object ID that was granted access, echoed back.

    DELIBERATELY EMITTED, UNLIKE MOST DIRECTORY IDENTIFIERS IN THIS SUITE. Elsewhere this library reports presence rather
    than emitting an object ID, because an ID copied into a consuming state file buys nothing. Here it is the opposite: the
    object ID **is** the assignment's identity and the whole content of the grant, so an access review that cannot see which
    principal was granted access cannot review anything. It is a directory identifier, not a credential.
  EOT
  value       = azurerm_managed_redis_access_policy_assignment.this.object_id
}

output "grants_full_data_access" {
  description = <<-EOT
    Constant `true`, and the most important thing to know before using this module.

    This resource takes no access-policy name and no access string. Microsoft documents what that means: "If you omit
    `accessString`, the user receives full access (`+@all ~*`)." So **every assignment this module creates grants every
    Redis command on every key** -- read, write, delete, `FLUSHALL`, `CONFIG`, the lot. There is no least-privilege mode
    here.

    This is not a default that can be flipped: the argument does not exist. Least privilege on Managed Redis needs a custom
    data access policy with an explicit access string (for example `+@read ~cache:*`), which is set through an ARM template,
    the REST API or the portal -- **not through this resource**. See
    `least_privilege_requires_a_mechanism_this_resource_does_not_expose`.

    So the honest framing of this module: it is the coarse-grained grant. Use it when full data access is genuinely what the
    principal needs, and reach for the ARM/REST path when it is not.
  EOT
  value       = true
}

output "least_privilege_requires_a_mechanism_this_resource_does_not_expose" {
  description = <<-EOT
    Constant `true`. Managed Redis supports custom data access policies built from Redis ACL access strings -- `+@read ~*`
    for read-only, `+@read +set ~Az*` to scope by key prefix, and so on. Microsoft also notes that an invalid ACL string
    makes the assignment fail with a `Failed` provisioning state.

    None of that is reachable from this resource: there is no access-string argument in the provider's schema. A
    least-privilege assignment therefore has to be made outside Terraform, and it will not be in this module's state.

    If you make one out of band against the same principal, expect a conflict: the ARM child name is the object ID, so the
    out-of-band assignment and this resource are **the same object**, and each will overwrite the other.
  EOT
  value       = true
}

output "entra_groups_are_not_supported_and_a_group_id_looks_identical" {
  description = <<-EOT
    Constant `true`. Microsoft: "Microsoft Entra groups aren't supported, so add individual users or service principals to
    the Redis users list."

    A group's Entra object ID is a GUID of exactly the same shape as a user's or a service principal's, so **no validation
    can tell them apart** -- this module accepts a group ID and Azure will not grant anything useful from it. The failure is
    at authentication time, in the application, not at plan or apply.

    The practical consequence: an access model built on Entra groups has to be flattened into individual principals here,
    and it has to be re-flattened whenever group membership changes. That is a real operational cost and it is the reason to
    prefer a small number of service principals or managed identities over per-user grants.
  EOT
  value       = true
}

output "entra_authentication_must_be_in_use_on_the_instance" {
  description = <<-EOT
    Constant `true`. This grant only takes effect if the instance actually accepts Microsoft Entra authentication, and that
    is governed by `default_database.access_keys_authentication_enabled` on the **other** resource -- which this module
    cannot see.

    An assignment against a key-only instance is created without error and grants nothing anyone will use. Failure timing:

    | When | What happens |
    |---|---|
    | `terraform validate` | Nothing. |
    | `terraform plan` | Nothing. |
    | `terraform apply` | Succeeds. The assignment exists. |
    | Drift on the next plan | **Never.** The assignment is exactly as declared. |
    | Azure error | **Never.** |
    | The application connecting with a token | Authentication fails, or silently falls back to a key. |

    `terraform-azurerm-managed-redis` already defaults `access_keys_authentication_enabled` to `false`, which is the state
    this module is designed for -- so the composition works if both modules are used together and nothing overrode it.
  EOT
  value       = true
}

output "disabling_access_keys_terminates_every_open_connection" {
  description = "Constant `true`. Microsoft: when access-key authentication is turned off, \"all existing client connections are terminated regardless of authentication method, so implement proper retry mechanisms for reconnecting.\" That switch lives on the instance rather than here, but it is the change this module's grants exist to make safe -- so plan the two together, and expect a connection blip when the keys go away rather than when the grant is added."
  value       = true
}

output "entra_authentication_requires_tls" {
  description = "Constant `true`. Microsoft: \"Microsoft Entra authentication is supported for SSL connections only.\" So a grant made here is unusable on an instance whose `default_database.client_protocol` is `Plaintext`. That argument is on the other resource; `terraform-azurerm-managed-redis` reports it as `traffic_is_encrypted_in_transit`, and the provider already defaults it to `Encrypted`."
  value       = true
}

output "one_assignment_per_principal_per_instance" {
  description = "Constant `true`. The ARM child name IS the object ID, so a principal can hold at most one assignment on an instance. Declaring this module twice for the same instance and principal is two Terraform resources owning one ARM object with no shared identity to conflict on -- both plan, both apply, and neither reports drift. Key a `for_each` by principal and the shape makes that impossible."
  value       = true
}

output "accepts_no_credential" {
  description = "Constant `true`. This module takes no key, password or token, and emits none. Nothing needs marking sensitive. Note the contrast with `terraform-azurerm-managed-redis`, where plan access IS credential access because the default database's access keys are computed, schema-sensitive attributes Terraform must read -- this module is the mechanism that lets you turn those keys off."
  value       = true
}

output "revoking_is_a_destroy_not_an_update" {
  description = "Constant `true`. Both arguments are force-new, so there is no way to move a grant from one principal to another in place: changing `object_id` destroys the old assignment and creates a new one. That is the correct behaviour for a grant, and it means a `for_each` keyed by principal gives you revocation by deleting a map entry."
  value       = true
}
