# Module: data_lake

Creates the S3 storage for the lake and seeds it with a medallion layout.

What it builds:

- A versioned, encrypted, fully-private S3 bucket with a random-suffixed name.
- `bronze/`, `silver/`, and `gold/` prefixes, each seeded with a marker object.
- A sample CSV uploaded to `bronze/sales/` so the crawler has data to read.
- An optional second bucket for Athena query results.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `bucket_prefix` | string | — | Base bucket name; a random suffix is appended. |
| `sample_data_path` | string | — | Local path to the CSV that seeds bronze. |
| `create_athena_bucket` | bool | `true` | Create a separate Athena results bucket. |
| `force_destroy` | bool | `true` | Let `destroy` empty buckets first. |
| `tags` | map(string) | `{}` | Common tags. |

## Outputs

| Name | Description |
|------|-------------|
| `bucket_id` | Data lake bucket name. |
| `bucket_arn` | Data lake bucket ARN. |
| `bronze_path` | `s3://` URI of the bronze layer (crawler target). |
| `athena_bucket_id` | Athena results bucket name, or `null`. |
