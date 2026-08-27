# ---------------------------------------------------------------------------
# IAM for Glue
#
# Glue needs an identity to act as when it crawls the lake. We give it a role
# it can assume, and we keep the S3 permissions as tight as we can: read-only,
# and only on the one bucket this project owns.
# ---------------------------------------------------------------------------

# Trust policy: who is allowed to assume this role. Here, only the Glue
# service. We build it with a data source instead of raw JSON so it is harder
# to typo and easier to read.
data "aws_iam_policy_document" "glue_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["glue.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "glue" {
  name               = "${var.name_prefix}-glue-role"
  assume_role_policy = data.aws_iam_policy_document.glue_assume.json

  tags = var.tags
}

# AWS publishes a managed policy with the baseline permissions Glue needs to
# function (logging, catalog access, etc.). Attaching it saves us from
# hand-writing — and getting wrong — a long list of Glue actions.
resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

# Least-privilege S3 access: list the bucket and read objects, nothing more,
# and only on this project's bucket. The crawler never needs to write to the
# lake, so we don't grant PutObject.
data "aws_iam_policy_document" "s3_read" {
  statement {
    sid       = "ListLakeBucket"
    effect    = "Allow"
    actions   = ["s3:GetBucketLocation", "s3:ListBucket"]
    resources = [var.lake_bucket_arn]
  }

  statement {
    sid       = "ReadLakeObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${var.lake_bucket_arn}/*"]
  }
}

resource "aws_iam_role_policy" "s3_read" {
  name   = "${var.name_prefix}-glue-s3-read"
  role   = aws_iam_role.glue.id
  policy = data.aws_iam_policy_document.s3_read.json
}
