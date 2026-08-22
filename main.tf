locals {
  # The instance Resource ID split into segments. The variable's anchored regex guarantees the shape, so the
  # positions are fixed:
  #   0 ""  1 "subscriptions"  2 <sub>  3 "resourceGroups"  4 <rg>
  #   5 "providers"  6 "Microsoft.Cache"  7 "redisEnterprise"  8 <name>
  # That is 9 elements, so the instance name is the LAST element and also index 8. Getting the offset wrong
  # yields the literal "redisEnterprise", which formats and validates perfectly.
  instance_segments = split("/", trimspace(var.managed_redis_id))

  subscription_id     = element(local.instance_segments, 2)
  resource_group_name = element(local.instance_segments, 4)
  instance_name       = element(local.instance_segments, length(local.instance_segments) - 1)

  # No lower-cased object_id local: the `object_id` output echoes the RESOURCE attribute rather than the
  # input, so Azure's own normalisation is what a consumer sees. A second, differently-normalised copy
  # would be a name for the same value that could disagree with it.
}

resource "azurerm_managed_redis_access_policy_assignment" "this" {
  managed_redis_id = var.managed_redis_id
  object_id        = var.object_id

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
