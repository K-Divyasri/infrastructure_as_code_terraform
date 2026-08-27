variable "bucket_prefix" {
  description = "Base name for the bucket. A random suffix is appended for global uniqueness."
  type        = string
}

variable "sample_data_path" {
  description = "Local path to the sample CSV that seeds the bronze layer."
  type        = string
}

variable "create_athena_bucket" {
  description = "Whether to create a separate bucket for Athena query results."
  type        = bool
  default     = true
}

variable "force_destroy" {
  description = "Allow `terraform destroy` to delete buckets even if they still contain objects."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Common tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
