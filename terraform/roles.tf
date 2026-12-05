# Lesson 2.3: the role hierarchy from docs/rbac.md.
# Object privileges come in 2.4, ownership in 2.5. TF_ADMIN is bootstrapped by hand.

locals {
  # Access roles hold object privileges.
  access_roles = [
    "AR_SAMPLE_DATA_READ",
    "AR_MARTS_READ",
    "AR_MARTS_AGG_READ",
    "AR_GOVERNANCE_APPLY",
    "AR_WH_USE",
  ]

  # Every role that reads the marts row by row inherits the same two access roles.
  marts_reader = ["AR_MARTS_READ", "AR_WH_USE"]

  # Functional role => access roles it inherits.
  functional_roles = {
    TRANSFORMER       = ["AR_SAMPLE_DATA_READ", "AR_WH_USE"]
    ANALYST_EU        = local.marts_reader
    ANALYST_US        = local.marts_reader
    ANALYST_GLOBAL    = local.marts_reader
    PII_READER        = local.marts_reader
    BRAND_TEAM_EU     = local.marts_reader
    BRAND_TEAM_US     = local.marts_reader
    BRAND_TEAM_GLOBAL = local.marts_reader
    GLOBAL_LEADER     = ["AR_MARTS_AGG_READ", "AR_WH_USE"]
    RAP_ADMIN         = ["AR_MARTS_READ", "AR_GOVERNANCE_APPLY", "AR_WH_USE"]
  }

  # One entry per "access role granted to functional role".
  inheritance = {
    for pair in flatten([
      for parent, children in local.functional_roles : [
        for child in children : { parent = parent, child = child }
      ]
    ]) : "${pair.child}__to__${pair.parent}" => pair
  }
}

resource "snowflake_account_role" "access" {
  for_each = toset(local.access_roles)
  name     = each.key
}

resource "snowflake_account_role" "functional" {
  for_each = local.functional_roles
  name     = each.key
}

resource "snowflake_grant_account_role" "access_to_functional" {
  for_each         = local.inheritance
  role_name        = snowflake_account_role.access[each.value.child].name
  parent_role_name = snowflake_account_role.functional[each.value.parent].name
}

resource "snowflake_grant_account_role" "functional_to_sysadmin" {
  for_each         = local.functional_roles
  role_name        = snowflake_account_role.functional[each.key].name
  parent_role_name = "SYSADMIN"
}
