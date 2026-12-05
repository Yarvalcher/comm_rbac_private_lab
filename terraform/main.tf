resource "snowflake_warehouse" "lab" {
  name                = "LAB_WH"
  warehouse_size      = "XSMALL"
  auto_suspend        = 60
  auto_resume         = "true"
  initially_suspended = true

  # Serverless billing; resource monitors don't cap it.
  enable_query_acceleration = "false"

    # Attached by hand as ACCOUNTADMIN; Terraform must not remove it.
  lifecycle {
    ignore_changes = [resource_monitor]
  }
}


resource "snowflake_database" "analytics" {
  name = "ANALYTICS"
}
