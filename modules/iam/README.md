# Module: iam

Creates the IAM role Glue assumes, with least-privilege access to the lake.

What it builds:

- An IAM role with a trust policy allowing `glue.amazonaws.com` to assume it.
- Attachment of the AWS-managed `AWSGlueServiceRole` policy (baseline Glue perms).
- An inline policy granting **read-only** S3 access scoped to the lake bucket only.

The crawler never writes to the lake, so no `PutObject` is granted.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `name_prefix` | string | — | Prefix for IAM resource names. |
| `lake_bucket_arn` | string | — | ARN of the bucket the role may read. |
| `tags` | map(string) | `{}` | Common tags. |

## Outputs

| Name | Description |
|------|-------------|
| `glue_role_arn` | ARN of the Glue role (passed to the crawler). |
| `glue_role_name` | Name of the Glue role. |
