variable "lifecycle_policies" {
  // Same shape as lifecycle_policies on nullstone/aws-s3-bucket, so a policy can be copied between the two.
  // Fields that S3 Express does not support stay in the type so that validation can reject them.
  // If they were left out, they would be dropped silently and a rule could delete more than intended.
  type = list(object({
    id     = string
    status = optional(string, "Enabled")

    filter = optional(object({
      prefix                   = optional(string)
      object_size_greater_than = optional(number)
      object_size_less_than    = optional(number)
      tags                     = optional(map(string))
    }))

    expiration = optional(object({
      days                         = optional(number)
      date                         = optional(string)
      expired_object_delete_marker = optional(bool)
    }))

    transitions = optional(list(object({
      days          = optional(number)
      date          = optional(string)
      storage_class = string
    })), [])

    noncurrent_version_expiration = optional(object({
      noncurrent_days           = optional(number)
      newer_noncurrent_versions = optional(number)
    }))

    noncurrent_version_transitions = optional(list(object({
      noncurrent_days           = optional(number)
      newer_noncurrent_versions = optional(number)
      storage_class             = string
    })), [])

    abort_incomplete_multipart_upload_days = optional(number)
  }))
  default     = []
  description = <<EOF
A list of lifecycle policies (rules) to apply to the bucket for automatically deleting objects.
When empty (the default), no lifecycle configuration is created.
Each policy is made up of a `filter` (which objects it applies to) and one or more actions (what to do and when).

id (required) is a name for the rule, unique within the bucket and up to 255 characters. It appears in the AWS console.
status is `Enabled` or `Disabled`, defaulting to `Enabled`. Disabling a rule keeps it defined but stops it running.

filter selects which objects the rule applies to. Omit it entirely to apply the rule to every object.
  - prefix                    (string) Applies only to objects whose name starts with this prefix.
  - object_size_greater_than  (number) Applies only to objects larger than this many bytes.
  - object_size_less_than     (number) Applies only to objects smaller than this many bytes.

expiration deletes objects:
  - days  (number) Days since the object's creation.

abort_incomplete_multipart_upload_days (number) aborts uploads that have not completed this many days after starting,
and deletes the parts already uploaded. Those parts are billed as storage but are invisible when listing the bucket.

This uses the same format as `lifecycle_policies` on `nullstone/aws-s3-bucket`.
S3 Express has no versioning, object tags, or other storage classes, so these fields are rejected:
filter.tags, expiration.date, expiration.expired_object_delete_marker, transitions,
noncurrent_version_expiration, and noncurrent_version_transitions.
EOF

  validation {
    condition     = length(distinct([for policy in var.lifecycle_policies : policy.id])) == length(var.lifecycle_policies)
    error_message = "Each lifecycle_policies[*].id must be unique within the bucket."
  }

  validation {
    condition     = alltrue([for policy in var.lifecycle_policies : length(policy.id) > 0 && length(policy.id) <= 255])
    error_message = "Each lifecycle_policies[*].id must be between 1 and 255 characters."
  }

  validation {
    condition     = alltrue([for policy in var.lifecycle_policies : contains(["Enabled", "Disabled"], policy.status)])
    error_message = "Each lifecycle_policies[*].status must be either Enabled or Disabled."
  }

  validation {
    condition = alltrue([
      for policy in var.lifecycle_policies :
      policy.filter == null ? true : length(coalesce(policy.filter.tags, {})) == 0
    ])
    error_message = "S3 Express does not support object tags, so filter.tags cannot be used."
  }

  validation {
    condition = alltrue([
      for policy in var.lifecycle_policies :
      policy.expiration == null ? true : (
        policy.expiration.date == null && policy.expiration.expired_object_delete_marker == null
      )
    ])
    error_message = "S3 Express supports expiration by days only. expiration.date and expiration.expired_object_delete_marker cannot be used."
  }

  validation {
    condition = alltrue([
      for policy in var.lifecycle_policies :
      length(policy.transitions) == 0 && length(policy.noncurrent_version_transitions) == 0
    ])
    error_message = "S3 Express has one storage class, so transitions and noncurrent_version_transitions cannot be used."
  }

  validation {
    condition     = alltrue([for policy in var.lifecycle_policies : policy.noncurrent_version_expiration == null])
    error_message = "S3 Express does not support versioning, so noncurrent_version_expiration cannot be used."
  }

  validation {
    condition = alltrue([
      for policy in var.lifecycle_policies :
      policy.expiration == null ? true : policy.expiration.days != null
    ])
    error_message = "Each expiration must set days."
  }

  // A rule that selects objects but does nothing to them is rejected as MalformedXML.
  validation {
    condition = alltrue([
      for policy in var.lifecycle_policies :
      policy.expiration != null || policy.abort_incomplete_multipart_upload_days != null
    ])
    error_message = "Each lifecycle policy must specify at least one action: expiration or abort_incomplete_multipart_upload_days."
  }
}
