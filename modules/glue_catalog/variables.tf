variable "database_name" {
  description = "Name of the Glue Data Catalog database."
  type        = string
}

variable "glue_role_arn" {
  description = "ARN of the IAM role the crawler assumes."
  type        = string
}

variable "s3_target_path" {
  description = "s3:// URI the crawler scans (the bronze layer)."
  type        = string
}

variable "crawler_schedule" {
  description = "Optional cron schedule for the crawler. Leave null for on-demand only."
  type        = string
  default     = null
}

variable "tags" {
  description = "Common tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
