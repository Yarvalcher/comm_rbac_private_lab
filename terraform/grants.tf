# Lesson 2.4: object privileges for the access roles (docs/rbac.md).
# SELECT on MARTS.AGG_ORDERS_GEO for AR_MARTS_AGG_READ waits until dbt builds the table.

locals {
  marts_read_roles = ["AR_MARTS_READ", "AR_MARTS_AGG_READ"]

  # Access role => schema it can use.
  schema_usage = {
    AR_MARTS_READ       = "MARTS"
    AR_MARTS_AGG_READ   = "MARTS"
    AR_GOVERNANCE_APPLY = "GOVERNANCE"
  }
}

resource "snowflake_grant_privileges_to_account_role" "warehouse_usage" {
  account_role_name = snowflake_account_role.access["AR_WH_USE"].name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.lab.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "sample_data" {
  account_role_name = snowflake_account_role.access["AR_SAMPLE_DATA_READ"].name
  privileges        = ["IMPORTED PRIVILEGES"]

  on_account_object {
    object_type = "DATABASE"
    object_name = "SNOWFLAKE_SAMPLE_DATA"
  }
}

resource "snowflake_grant_privileges_to_account_role" "database_usage" {
  for_each          = local.schema_usage
  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.analytics.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "schema_usage" {
  for_each          = local.schema_usage
  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["USAGE"]

  on_schema {
    schema_name = snowflake_schema.analytics[each.value].fully_qualified_name
  }
}

# Current objects.
resource "snowflake_grant_privileges_to_account_role" "marts_select_all" {
  for_each          = toset(["TABLES", "VIEWS"])
  account_role_name = snowflake_account_role.access["AR_MARTS_READ"].name
  privileges        = ["SELECT"]

  on_schema_object {
    all {
      object_type_plural = each.key
      in_schema          = snowflake_schema.analytics["MARTS"].fully_qualified_name
    }
  }
}

# Objects created later.
resource "snowflake_grant_privileges_to_account_role" "marts_select_future" {
  for_each          = toset(["TABLES", "VIEWS"])
  account_role_name = snowflake_account_role.access["AR_MARTS_READ"].name
  privileges        = ["SELECT"]

  on_schema_object {
    future {
      object_type_plural = each.key
      in_schema          = snowflake_schema.analytics["MARTS"].fully_qualified_name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "governance_create" {
  account_role_name = snowflake_account_role.access["AR_GOVERNANCE_APPLY"].name
  privileges = [
    "CREATE AGGREGATION POLICY",
    "CREATE MASKING POLICY",
    "CREATE ROW ACCESS POLICY",
  ]

  on_schema {
    schema_name = snowflake_schema.analytics["GOVERNANCE"].fully_qualified_name
  }
}

# Snowflake only offers APPLY for these at account level.
# resource "snowflake_grant_privileges_to_account_role" "governance_apply" {
#  account_role_name = snowflake_account_role.access["AR_GOVERNANCE_APPLY"].name
#  privileges = [
#    "APPLY AGGREGATION POLICY",
#    "APPLY MASKING POLICY",
#    "APPLY ROW ACCESS POLICY",
#  ]
#  on_account = true
# }
