output "bucket_id" {
  description = "Name of the data lake bucket."
  value       = aws_s3_bucket.lake.id
}

output "bucket_arn" {
  description = "ARN of the data lake bucket (used by the IAM module to scope permissions)."
  value       = aws_s3_bucket.lake.arn
}

output "bronze_path" {
  description = "s3:// URI of the bronze layer, used as the Glue crawler target."
  value       = "s3://${aws_s3_bucket.lake.id}/bronze/"
}

output "athena_bucket_id" {
  description = "Name of the Athena results bucket, or null if it was not created."
  value       = var.create_athena_bucket ? aws_s3_bucket.athena_results[0].id : null
}
