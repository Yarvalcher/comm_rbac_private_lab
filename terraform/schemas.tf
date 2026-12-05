# Lesson 2.4: schemas the access roles reach (docs/data_schema.md).
# Ownership of STAGING and MARTS moves to TRANSFORMER in 2.5.

resource "snowflake_schema" "analytics" {
  for_each = toset(["STAGING", "MARTS", "GOVERNANCE"])
  database = snowflake_database.analytics.name
  name     = each.key
}
