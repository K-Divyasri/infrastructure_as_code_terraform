variable "name_prefix" {
  description = "Prefix for IAM resource names, e.g. \"acme-dev\"."
  type        = string
}

variable "lake_bucket_arn" {
  description = "ARN of the data lake bucket the Glue role may read."
  type        = string
}

variable "tags" {
  description = "Common tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
