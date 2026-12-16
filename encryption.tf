// Without a key, S3 encrypts the bucket with S3-managed keys.
data "ns_connection" "kms_key" {
  name     = "kms_key"
  contract = "datastore/aws/kms"
  optional = true
}

locals {
  kms_key_arn = try(data.ns_connection.kms_key.outputs.kms_key_arn, "")
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_directory_bucket.this.bucket

  rule {
    // Always on for S3 Express
    bucket_key_enabled = true

    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = local.kms_key_arn
    }
  }

  count = local.kms_key_arn != "" ? 1 : 0
}
