# Lesson 2.6: service users (docs/rbac.md).
# SVC_TERRAFORM is bootstrapped by hand. SVC_AGENT_CALLER is too: see
# bootstrap/04_agent_caller.sql.

variable "service_public_keys" {
  type        = map(string)
  description = "Service user name => RSA public key, one line, without the BEGIN/END lines"
}

locals {
  # Service user => the one functional role it logs in with.
  service_users = {
    SVC_DBT          = "TRANSFORMER"
    SVC_RAP_DEPLOYER = "RAP_ADMIN"
  }
}

resource "snowflake_service_user" "this" {
  for_each          = local.service_users
  name              = each.key
  rsa_public_key    = var.service_public_keys[each.key]
  default_role      = snowflake_account_role.functional[each.value].name
  default_warehouse = snowflake_warehouse.lab.name
}

# default_role doesn't grant the role; this does.
resource "snowflake_grant_account_role" "to_service_user" {
  for_each  = local.service_users
  role_name = snowflake_account_role.functional[each.value].name
  user_name = snowflake_service_user.this[each.key].name
}