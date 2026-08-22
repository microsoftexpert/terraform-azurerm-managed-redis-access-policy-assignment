variable "managed_redis_id" {
  type        = string
  description = <<-EOT
    The Resource ID of the Managed Redis instance to grant access on. Required, and changing it forces a new assignment.

    Shape: `/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Cache/redisEnterprise/<name>`

    THE ASSIGNMENT IS ALWAYS MADE ON THE `default` DATABASE. The provider states it outright, and the import path shows it:
    `.../redisEnterprise/<cluster>/databases/default/accessPolicyAssignments/<object-id>`. There is no database argument,
    because Managed Redis exposes exactly one database and this resource targets it unconditionally.

    THIS GRANT ONLY MATTERS IF THE INSTANCE ACCEPTS MICROSOFT ENTRA AUTHENTICATION. Nothing here can check the instance's
    `default_database.access_keys_authentication_enabled` -- that is an argument on the other resource -- so an assignment
    against a key-only instance is created successfully and does nothing useful. See
    `entra_authentication_must_be_in_use_on_the_instance`.
  EOT

  validation {
    condition = can(regex(
      "^/subscriptions/[0-9a-fA-F-]{36}/resourceGroups/[^/]+/providers/Microsoft[.]Cache/redisEnterprise/[^/]+$",
      trimspace(var.managed_redis_id)
    ))
    error_message = "managed_redis_id must be a Managed Redis Resource ID ending `/providers/Microsoft.Cache/redisEnterprise/<name>`. Pass `module.<redis>.id`. Note the ARM type is `redisEnterprise`, not `redis` -- an azurerm_redis_cache ID (which uses `/providers/Microsoft.Cache/redis/<name>`) is a DIFFERENT service, has its own separate access-policy resources, and is rejected here. The pattern is anchored at both ends, so the `/databases/default` child path cannot slip through either."
  }
}

variable "object_id" {
  type        = string
  description = <<-EOT
    The Microsoft Entra object ID of the principal being granted access. Required, and changing it forces a new assignment.

    THE OBJECT ID BECOMES THE ARM CHILD NAME. That is why this resource has no `name` argument at all -- the assignment is
    identified by the principal it grants. One consequence: **one principal can hold at most one assignment per instance**,
    so re-granting is idempotent and there is nothing to name or key by.

    IT MUST BE A USER, SERVICE PRINCIPAL OR MANAGED IDENTITY -- NOT A GROUP. Microsoft: "Microsoft Entra groups aren't
    supported, so add individual users or service principals to the Redis users list." A group's object ID is a GUID of
    exactly the same shape as a user's, so **nothing here can tell them apart** and this is reported rather than rejected.
    See `entra_groups_are_not_supported_and_a_group_id_looks_identical`.

    For a managed identity, this is the identity's PRINCIPAL ID -- not its client ID and not its Resource ID. All three
    exist and two of them are GUIDs.
  EOT

  validation {
    condition     = length(trimspace(var.object_id)) > 0
    error_message = "object_id must not be empty or whitespace."
  }

  validation {
    condition = can(regex(
      "^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", trimspace(var.object_id)
    ))
    error_message = "object_id must be a GUID. This is the principal's Entra OBJECT ID, not a user principal name -- \"analyst@example.com\" is rejected. Retrieve it with `az ad user show --id <upn> --query id`, `az ad sp show --id <appId> --query id`, or from a managed identity module's `principal_id` output. Note a managed identity's CLIENT ID is also a GUID and is the wrong one."
  }

  validation {
    condition     = !strcontains(var.object_id, "/")
    error_message = "object_id contains \"/\", which means a Resource ID was passed where a bare object ID was wanted. For a user-assigned identity, pass its `principal_id`, not its `id`."
  }
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<-EOT
    Per-operation timeouts. The provider's defaults are create 30m, read 5m, delete 30m.

    THERE IS NO `update` TIMEOUT ON THIS RESOURCE, AND THIS TYPE HAS EXACTLY THREE KEYS. Both arguments are force-new, so
    there is no update operation -- changing either the instance or the principal replaces the assignment. A `timeouts`
    block copied here from a resource that does have one **silently loses its `update` key**, because object-type conversion
    discards extra attributes with no error at all.

    The sibling `terraform-azurerm-managed-redis` and `terraform-azurerm-managed-redis-geo-replication` modules both have
    all four keys, so a block copied from either one loses `update` here.

    Values are Go duration strings: "30m", "1h", "90s".
  EOT

  validation {
    condition = var.timeouts == null || alltrue([
      for v in [
        try(var.timeouts.create, null),
        try(var.timeouts.read, null),
        try(var.timeouts.delete, null),
      ] : v == null ? true : can(regex("^(0|([0-9]+([.][0-9]+)?(ns|us|ms|s|m|h))+)$", v))
    ])
    error_message = "Each timeouts value must be a Go duration string: a decimal number and a unit, one or more times, or a bare 0 -- ns, us, ms, s, m and h are all accepted and they may be combined -- \"30m\", \"1h\", \"90s\". A bare number is not accepted, and neither is a compound form such as \"1h30m\"."
  }
}
