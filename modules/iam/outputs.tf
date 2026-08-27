output "glue_role_arn" {
  description = "ARN of the role Glue assumes (passed to the crawler)."
  value       = aws_iam_role.glue.arn
}

output "glue_role_name" {
  description = "Name of the Glue role."
  value       = aws_iam_role.glue.name
}
