output "data_lake_bucket" {
  description = "Name of the S3 data lake bucket."
  value       = module.data_lake.bucket_id
}

output "data_lake_bucket_arn" {
  description = "ARN of the S3 data lake bucket."
  value       = module.data_lake.bucket_arn
}

output "athena_results_bucket" {
  description = "Name of the Athena results bucket (null if not created)."
  value       = module.data_lake.athena_bucket_id
}

output "glue_database" {
  description = "Glue Data Catalog database name."
  value       = module.glue_catalog.database_name
}

output "glue_crawler" {
  description = "Glue crawler name."
  value       = module.glue_catalog.crawler_name
}

output "glue_role_arn" {
  description = "ARN of the IAM role Glue assumes."
  value       = module.iam.glue_role_arn
}

# A friendly closing message so a beginner knows what to actually do after
# `apply` finishes, without hunting through docs.
output "next_steps" {
  description = "What to run after apply."
  value       = <<-EOT
    Infrastructure is up. Next:
      1. Kick off the crawler so it builds tables from the sample data:
           aws glue start-crawler --name ${module.glue_catalog.crawler_name}
      2. Check the tables it created:
           aws glue get-tables --database-name ${module.glue_catalog.database_name}
      3. Query them in the Athena console (set the results location to
         s3://${coalesce(module.data_lake.athena_bucket_id, "<your-athena-bucket>")}/).
      4. When you're done, tear it all down to stay free:
           terraform destroy
  EOT
}
