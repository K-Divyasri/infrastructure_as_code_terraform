# Module: glue_catalog

Creates the Glue Data Catalog database and a crawler pointed at the bronze layer.

What it builds:

- An `aws_glue_catalog_database` to hold the lake's tables.
- An `aws_glue_crawler` that scans the bronze `s3://` path, infers a schema,
  and registers tables prefixed with `bronze_`.

The crawler is **on-demand by default** (no schedule) so a free-tier account
doesn't accrue unexpected runs. Run it with:

```bash
aws glue start-crawler --name <crawler_name>
```

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `database_name` | string | — | Catalog database name. |
| `glue_role_arn` | string | — | Role the crawler assumes (from the iam module). |
| `s3_target_path` | string | — | `s3://` URI to scan (from the data_lake module). |
| `crawler_schedule` | string | `null` | Optional cron; null = on-demand. |
| `tags` | map(string) | `{}` | Common tags. |

## Outputs

| Name | Description |
|------|-------------|
| `database_name` | Catalog database name. |
| `crawler_name` | Crawler name. |
