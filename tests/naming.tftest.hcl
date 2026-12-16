# Run: tofu test

mock_provider "ns" {
  mock_data "ns_workspace" {
    defaults = {
      block_ref = "a-very-long-block-name-that-goes-on-and-on-and-on-abcde"
      aws_tags  = {}
    }
  }
  mock_data "ns_connection" {
    defaults = { outputs = { vpc_id = "vpc-1", private_subnet_ids = ["subnet-a"] } }
  }
}

mock_provider "aws" {
  mock_data "aws_subnet" {
    defaults = { availability_zone_id = "apse3-az1" }
  }
}

mock_provider "random" {
  mock_resource "random_string" {
    defaults = { result = "abcde" }
  }
}

override_data {
  target = data.aws_subnet.private
  values = { availability_zone_id = "apse3-az1" }
}

run "long_names_are_truncated" {
  assert {
    condition     = length(output.db_hostname) <= 63 && endswith(output.db_hostname, "-abcde--apse3-az1--x-s3")
    error_message = "bucket name must fit in 63 characters and keep its suffixes"
  }
}
