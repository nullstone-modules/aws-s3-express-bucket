locals {
  // Bucket names are limited to 63 characters, including the zone suffix (up to 17) and random suffix (6).
  bucket_prefix = trimsuffix(substr(local.block_ref, 0, 40), "-")
  bucket_name   = "${local.bucket_prefix}-${random_string.resource_suffix.result}--${local.zone_id}--x-s3"
}

resource "aws_s3_directory_bucket" "this" {
  bucket        = local.bucket_name
  force_destroy = true
  tags          = local.tags

  location {
    name = local.zone_id
  }
}
