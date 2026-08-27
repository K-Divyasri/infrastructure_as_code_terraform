# ---------------------------------------------------------------------------
# Root configuration
#
# This file wires the three modules together. The data flows in one direction:
#
#   data_lake  ──bucket_arn──▶  iam  ──role_arn──▶  glue_catalog
#       │                                                 ▲
#       └────────────── bronze_path ─────────────────────┘
#
# The lake is created first; IAM scopes its permissions to that exact bucket;
# Glue then uses the IAM role and the bronze path as its crawl target.
# ---------------------------------------------------------------------------

locals {
  # The tag map applied everywhere. managed_by = "terraform" is the signal to
  # future-you (and teammates) that this resource is code-owned — don't edit it
  # by hand in the console.
  common_tags = {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  }

  # A name stem reused across resources, e.g. "datalake-demo-dev".
  name_prefix = "${var.project_name}-${var.environment}"
}

module "data_lake" {
  source = "./modules/data_lake"

  bucket_prefix        = local.name_prefix
  sample_data_path     = "${path.module}/sample_data/sample_sales.csv"
  create_athena_bucket = var.create_athena_bucket
  force_destroy        = var.force_destroy_buckets
  tags                 = local.common_tags
}

module "iam" {
  source = "./modules/iam"

  name_prefix     = local.name_prefix
  lake_bucket_arn = module.data_lake.bucket_arn
  tags            = local.common_tags
}

module "glue_catalog" {
  source = "./modules/glue_catalog"

  database_name    = replace("${local.name_prefix}_db", "-", "_") # Glue DB names can't contain hyphens
  glue_role_arn    = module.iam.glue_role_arn
  s3_target_path   = module.data_lake.bronze_path
  crawler_schedule = var.crawler_schedule
  tags             = local.common_tags
}
