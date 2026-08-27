variable "aws_region" {
  description = "AWS region to deploy into. us-east-1 is the cheapest for free-tier experiments."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short project name. Used to build bucket and resource names, so keep it lowercase, no spaces."
  type        = string
  default     = "datalake-demo"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name may only contain lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment label (dev/staging/prod). Tags resources and namespaces names."
  type        = string
  default     = "dev"
}

variable "create_athena_bucket" {
  description = "Create a second bucket for Athena query results."
  type        = bool
  default     = true
}

variable "force_destroy_buckets" {
  description = "Let `terraform destroy` delete buckets even when they still hold objects. True is convenient for a demo; set false for real data."
  type        = bool
  default     = true
}

variable "crawler_schedule" {
  description = "Optional cron expression for the Glue crawler, e.g. \"cron(0 6 * * ? *)\". Leave null to run it on demand."
  type        = string
  default     = null
}
