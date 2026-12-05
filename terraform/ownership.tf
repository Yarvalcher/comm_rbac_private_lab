# Lesson 2.5: TRANSFORMER owns the schemas dbt builds into.

# Lets Terraform keep managing the schemas after it gives up ownership.
resource "snowflake_grant_account_role" "transformer_to_tf_admin" {
  role_name        = snowflake_account_role.functional["TRANSFORMER"].name
  parent_role_name = "TF_ADMIN"
}

# Without database USAGE, owning a schema inside it isn't enough.
resource "snowflake_grant_privileges_to_account_role" "transformer_database_usage" {
  account_role_name = snowflake_account_role.functional["TRANSFORMER"].name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.analytics.name
  }
}

resource "snowflake_grant_ownership" "schemas" {
  for_each            = toset(["STAGING", "MARTS"])
  account_role_name   = snowflake_account_role.functional["TRANSFORMER"].name
  outbound_privileges = "COPY" # keep the existing grants on the schema

  on {
    object_type = "SCHEMA"
    object_name = snowflake_schema.analytics[each.key].fully_qualified_name
  }

  depends_on = [
    snowflake_grant_account_role.transformer_to_tf_admin,
    snowflake_grant_privileges_to_account_role.schema_usage,
    snowflake_grant_privileges_to_account_role.marts_select_all,
    snowflake_grant_privileges_to_account_role.marts_select_future,
  ]
}