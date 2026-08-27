# ---------------------------------------------------------------------------
# Glue Data Catalog
#
# The catalog is the "table of contents" for the lake. A database groups the
# tables; the crawler scans the bronze prefix, infers a schema from the files
# it finds, and registers tables we can then query with Athena.
# ---------------------------------------------------------------------------

resource "aws_glue_catalog_database" "this" {
  name        = var.database_name
  description = "Data Catalog database for the ${var.database_name} lake."
}

resource "aws_glue_crawler" "bronze" {
  name          = "${var.database_name}-bronze-crawler"
  role          = var.glue_role_arn
  database_name = aws_glue_catalog_database.this.name
  description   = "Infers schema from raw files in the bronze layer."

  s3_target {
    path = var.s3_target_path
  }

  # A schedule is optional. By default we leave it unset so the crawler only
  # runs when you trigger it by hand (or via `aws glue start-crawler`). That
  # keeps a free-tier account from racking up surprise crawler runs. Supply a
  # cron expression to turn on automatic runs.
  schedule = var.crawler_schedule

  # Tables the crawler creates are prefixed so they are easy to spot in Athena.
  table_prefix = "bronze_"

  # When the crawler re-runs and the data has changed, update the table in
  # place and log anything it deletes rather than silently dropping tables.
  schema_change_policy {
    update_behavior = "UPDATE_IN_DATABASE"
    delete_behavior = "LOG"
  }

  tags = var.tags
}
