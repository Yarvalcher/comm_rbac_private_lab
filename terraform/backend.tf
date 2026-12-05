# Lesson 2.2: remote state with native S3 locking.
# The bucket and CLI profile come from backend.hcl, which Git ignores:
#   terraform init -backend-config=backend.hcl
terraform {
  backend "s3" {
    key          = "snowflake/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
  }
}
