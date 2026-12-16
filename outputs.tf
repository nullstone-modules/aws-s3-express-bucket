output "db_arn" {
  value       = aws_s3_directory_bucket.this.arn
  description = "string ||| The ARN of the S3 Express bucket."
}

output "db_protocol" {
  value       = "s3"
  description = "string ||| The protocol used to connect to the bucket."
}

output "db_hostname" {
  value       = aws_s3_directory_bucket.this.bucket
  description = "string ||| The name of the S3 Express bucket."
}

output "db_port" {
  value       = ""
  description = "string ||| The port for S3 buckets is blank."
}

output "db_region" {
  value       = local.region
  description = "string ||| The region of the S3 Express bucket."
}

output "kms_key_arn" {
  value       = local.kms_key_arn
  description = "string ||| The ARN of the customer-managed KMS key encrypting the bucket. Blank when the bucket uses S3-managed keys."
}

output "availability_zone_id" {
  value       = local.zone_id
  description = "string ||| The ID of the availability zone that holds the bucket (e.g. use1-az4)."
}

output "vpc_id" {
  value       = local.vpc_id
  description = "string ||| The VPC used to choose the availability zone."
}
