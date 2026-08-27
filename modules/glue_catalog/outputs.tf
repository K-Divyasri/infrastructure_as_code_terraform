output "database_name" {
  description = "Name of the Glue Data Catalog database."
  value       = aws_glue_catalog_database.this.name
}

output "crawler_name" {
  description = "Name of the bronze crawler (use with `aws glue start-crawler`)."
  value       = aws_glue_crawler.bronze.name
}
