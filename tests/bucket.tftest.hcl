# Run: tofu test

mock_provider "ns" {
  mock_data "ns_workspace" {
    defaults = {
      block_ref = "cache-abc"
      aws_tags  = { "Stack" = "primary" }
    }
  }
  mock_data "ns_connection" {
    defaults = { outputs = {} }
  }
}

mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
}

mock_provider "random" {
  mock_resource "random_string" {
    defaults = { result = "abcde" }
  }
}

override_data {
  target = data.ns_connection.network
  values = { outputs = { vpc_id = "vpc-1", private_subnet_ids = ["subnet-a", "subnet-b", "subnet-c"] } }
}

override_data {
  target = data.aws_subnet.private
  values = { availability_zone_id = "use1-az6" }
}

run "places_bucket_in_network_zone" {
  assert {
    condition     = output.availability_zone_id == "use1-az6" && one(resource.aws_s3_directory_bucket.this.location).name == "use1-az6"
    error_message = "bucket must be in the zone of the private subnets"
  }

  assert {
    condition     = output.db_hostname == "cache-abc-abcde--use1-az6--x-s3"
    error_message = "bucket name must end with the zone ID and --x-s3"
  }

  assert {
    condition     = length(resource.aws_s3_bucket_server_side_encryption_configuration.this) == 0 && output.kms_key_arn == ""
    error_message = "S3-managed keys must be the default"
  }
}

# Shares state with the run above.
run "zone_survives_subnet_changes" {
  override_data {
    target = data.aws_subnet.private
    values = { availability_zone_id = "use1-az5" }
  }

  assert {
    condition     = output.availability_zone_id == "use1-az6" && output.db_hostname == "cache-abc-abcde--use1-az6--x-s3"
    error_message = "an existing bucket must not move when the network changes"
  }
}

run "customer_managed_key" {
  override_data {
    target = data.ns_connection.kms_key
    values = { outputs = { kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/11111111-1111-1111-1111-111111111111" } }
  }

  assert {
    condition     = one(one(resource.aws_s3_bucket_server_side_encryption_configuration.this[0].rule).apply_server_side_encryption_by_default).kms_master_key_id == output.kms_key_arn && output.kms_key_arn != ""
    error_message = "a connected key must encrypt the bucket"
  }
}

run "rejects_unsupported_zones" {
  command = plan

  override_data {
    target = data.aws_subnet.private
    values = { availability_zone_id = "use1-az1" }
  }

  expect_failures = [terraform_data.zone_id]
}

run "no_lifecycle_by_default" {
  assert {
    condition     = length(resource.aws_s3_bucket_lifecycle_configuration.this) == 0
    error_message = "no lifecycle configuration must exist unless lifecycle_policies is set"
  }
}

run "lifecycle_policies" {
  variables {
    lifecycle_policies = [
      {
        id         = "expire-all"
        expiration = { days = 30 }
      },
      {
        id                                     = "expire-tmp"
        filter                                 = { prefix = "tmp/", object_size_greater_than = 1024 }
        expiration                             = { days = 1 }
        abort_incomplete_multipart_upload_days = 2
      },
    ]
  }

  assert {
    condition     = resource.aws_s3_bucket_lifecycle_configuration.this[0].rule[0].expiration[0].days == 30
    error_message = "expiration.days must set the age at which objects are deleted"
  }

  assert {
    condition     = length(resource.aws_s3_bucket_lifecycle_configuration.this[0].rule[0].filter[0].and) == 0
    error_message = "a policy without a filter must apply to every object"
  }

  assert {
    condition     = resource.aws_s3_bucket_lifecycle_configuration.this[0].rule[1].filter[0].and[0].prefix == "tmp/" && resource.aws_s3_bucket_lifecycle_configuration.this[0].rule[1].filter[0].and[0].object_size_greater_than == 1024
    error_message = "two filter conditions must be wrapped in an and block"
  }

  assert {
    condition     = resource.aws_s3_bucket_lifecycle_configuration.this[0].rule[1].abort_incomplete_multipart_upload[0].days_after_initiation == 2
    error_message = "abort_incomplete_multipart_upload_days must set the abort age"
  }
}

run "rejects_tag_filters" {
  command = plan

  variables {
    lifecycle_policies = [{ id = "tagged", filter = { tags = { tier = "tmp" } }, expiration = { days = 1 } }]
  }

  expect_failures = [var.lifecycle_policies]
}

run "rejects_transitions" {
  command = plan

  variables {
    lifecycle_policies = [{ id = "archive", transitions = [{ days = 30, storage_class = "GLACIER" }] }]
  }

  expect_failures = [var.lifecycle_policies]
}

run "rejects_policies_without_actions" {
  command = plan

  variables {
    lifecycle_policies = [{ id = "nothing", filter = { prefix = "tmp/" } }]
  }

  expect_failures = [var.lifecycle_policies]
}
