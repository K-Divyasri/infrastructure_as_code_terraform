# ---------------------------------------------------------------------------
# Data lake storage
#
# This module owns everything that touches S3: the main lake bucket, its
# security settings, the medallion (bronze/silver/gold) prefix layout, and
# an optional bucket for Athena query results.
#
# S3 bucket names are GLOBALLY unique across all AWS accounts, so we tack a
# short random suffix onto the name the caller gives us. That way two people
# cloning this repo don't collide on "acme-datalake".
# ---------------------------------------------------------------------------

resource "random_id" "suffix" {
  byte_length = 4
}

locals {
  bucket_name        = "${var.bucket_prefix}-${random_id.suffix.hex}"
  athena_bucket_name = "${var.bucket_prefix}-athena-${random_id.suffix.hex}"

  # The three medallion layers. Raw data lands in bronze, gets cleaned into
  # silver, and is aggregated into gold. We seed each one with a tiny marker
  # object because S3 has no real "folders" — a prefix only exists once an
  # object uses it.
  layers = toset(["bronze", "silver", "gold"])
}

# --- Main data lake bucket --------------------------------------------------

resource "aws_s3_bucket" "lake" {
  bucket = local.bucket_name

  # force_destroy lets `terraform destroy` empty the bucket first. Handy for a
  # throwaway portfolio/free-tier project; you would set this to false for
  # anything holding data you care about.
  force_destroy = var.force_destroy

  tags = merge(var.tags, { Name = local.bucket_name })
}

# Versioning keeps old copies of an object when it is overwritten or deleted.
# It is the cheapest insurance against "oops I clobbered the file".
resource "aws_s3_bucket_versioning" "lake" {
  bucket = aws_s3_bucket.lake.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt every object at rest. SSE-S3 (AES256) is free and requires no key
# management, which is the right default for a learning project.
resource "aws_s3_bucket_server_side_encryption_configuration" "lake" {
  bucket = aws_s3_bucket.lake.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Belt and braces: explicitly block ALL public access. A data lake should
# never be reachable from the open internet.
resource "aws_s3_bucket_public_access_block" "lake" {
  bucket = aws_s3_bucket.lake.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- Medallion prefixes -----------------------------------------------------
# for_each over the layer set creates one marker object per layer. Using
# for_each (rather than count) means the resources are keyed by name, so
# adding/removing a layer later won't churn the others.
resource "aws_s3_object" "layer_marker" {
  for_each = local.layers

  bucket  = aws_s3_bucket.lake.id
  key     = "${each.value}/_layer.txt"
  content = "Medallion layer: ${each.value}\nManaged by Terraform. Do not edit by hand.\n"

  tags = var.tags
}

# --- Seed sample data into bronze ------------------------------------------
# Upload the sample CSV so the Glue crawler has something real to read on the
# very first apply. etag tracks the file contents, so editing the CSV and
# re-applying re-uploads it.
resource "aws_s3_object" "sample_sales" {
  bucket = aws_s3_bucket.lake.id
  key    = "bronze/sales/sample_sales.csv"
  source = var.sample_data_path
  etag   = filemd5(var.sample_data_path)

  tags = var.tags
}

# --- Optional Athena results bucket ----------------------------------------
# Athena needs a place to write query results. We keep it separate from the
# lake so result files never get mistaken for source data. count is correct
# here because it is a simple on/off toggle.
resource "aws_s3_bucket" "athena_results" {
  count = var.create_athena_bucket ? 1 : 0

  bucket        = local.athena_bucket_name
  force_destroy = var.force_destroy

  tags = merge(var.tags, { Name = local.athena_bucket_name })
}

resource "aws_s3_bucket_public_access_block" "athena_results" {
  count = var.create_athena_bucket ? 1 : 0

  bucket = aws_s3_bucket.athena_results[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "athena_results" {
  count = var.create_athena_bucket ? 1 : 0

  bucket = aws_s3_bucket.athena_results[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
