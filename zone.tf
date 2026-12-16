locals {
  // AWS has no API that lists these.
  // https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-express-Endpoints.html
  supported_zone_ids = [
    "afs1-az1",
    "ape1-az1",
    "apne1-az1", "apne1-az4",
    "apne2-az3",
    "apne3-az3",
    "aps1-az1", "aps1-az3",
    "aps2-az2",
    "apse1-az1",
    "apse2-az1",
    "apse3-az1",
    "apse4-az2",
    "apse7-az1",
    "cac1-az1",
    "euc1-az1", "euc1-az2",
    "eun1-az1", "eun1-az2", "eun1-az3",
    "eus1-az3",
    "euw1-az1", "euw1-az3",
    "euw2-az1",
    "euw3-az1",
    "ilc1-az1",
    "sae1-az1",
    "use1-az4", "use1-az5", "use1-az6",
    "use2-az1", "use2-az2",
    "usw1-az1",
    "usw2-az1", "usw2-az3", "usw2-az4",
  ]

  private_zone_ids = data.aws_subnet.private[*].availability_zone_id

  // First private subnet in a supported zone
  candidate_zone_id = try([for id in local.private_zone_ids : id if contains(local.supported_zone_ids, id)][0], "")
}

// Holds the zone chosen at creation. Changing the zone would replace the bucket and delete its data.
resource "terraform_data" "zone_id" {
  input = local.candidate_zone_id

  lifecycle {
    ignore_changes = [input]

    precondition {
      condition     = local.candidate_zone_id != ""
      error_message = "S3 Express is not available in any zone used by the network's private subnets (${join(", ", local.private_zone_ids)})."
    }
  }
}

locals {
  zone_id = terraform_data.zone_id.output
}
