data "ns_connection" "network" {
  name     = "network"
  contract = "network/aws/vpc"
}

locals {
  vpc_id             = data.ns_connection.network.outputs.vpc_id
  private_subnet_ids = data.ns_connection.network.outputs.private_subnet_ids
}

data "aws_subnet" "private" {
  count = length(local.private_subnet_ids)
  id    = local.private_subnet_ids[count.index]
}
