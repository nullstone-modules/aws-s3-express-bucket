locals {
  // Normalized so every policy has a filter of the same shape, whether or not it declared one.
  // An absent filter and an empty filter both mean "every object".
  lifecycle_filters = {
    for policy in var.lifecycle_policies : policy.id => {
      prefix                   = policy.filter == null ? null : policy.filter.prefix
      object_size_greater_than = policy.filter == null ? null : policy.filter.object_size_greater_than
      object_size_less_than    = policy.filter == null ? null : policy.filter.object_size_less_than
    }
  }

  // S3 accepts at most one condition directly inside Filter.
  // Two or more must be wrapped in an `and` block, and `and` is invalid with fewer than two.
  lifecycle_filter_conditions = {
    for id, filter in local.lifecycle_filters : id => (
      (filter.prefix != null ? 1 : 0) +
      (filter.object_size_greater_than != null ? 1 : 0) +
      (filter.object_size_less_than != null ? 1 : 0)
    )
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  count = length(var.lifecycle_policies) > 0 ? 1 : 0

  bucket = aws_s3_directory_bucket.this.bucket

  dynamic "rule" {
    for_each = var.lifecycle_policies

    content {
      id     = rule.value.id
      status = rule.value.status

      filter {
        // Only populated in the single-condition case. With two or more, the `and` block carries them.
        prefix                   = local.lifecycle_filter_conditions[rule.value.id] == 1 ? local.lifecycle_filters[rule.value.id].prefix : null
        object_size_greater_than = local.lifecycle_filter_conditions[rule.value.id] == 1 ? local.lifecycle_filters[rule.value.id].object_size_greater_than : null
        object_size_less_than    = local.lifecycle_filter_conditions[rule.value.id] == 1 ? local.lifecycle_filters[rule.value.id].object_size_less_than : null

        dynamic "and" {
          for_each = local.lifecycle_filter_conditions[rule.value.id] > 1 ? [local.lifecycle_filters[rule.value.id]] : []

          content {
            prefix                   = and.value.prefix
            object_size_greater_than = and.value.object_size_greater_than
            object_size_less_than    = and.value.object_size_less_than
          }
        }
      }

      dynamic "expiration" {
        for_each = rule.value.expiration == null ? [] : [rule.value.expiration]

        content {
          days = expiration.value.days
        }
      }

      dynamic "abort_incomplete_multipart_upload" {
        for_each = rule.value.abort_incomplete_multipart_upload_days == null ? [] : [rule.value.abort_incomplete_multipart_upload_days]

        content {
          days_after_initiation = abort_incomplete_multipart_upload.value
        }
      }
    }
  }
}
