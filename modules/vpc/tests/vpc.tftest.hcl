# Unit tests for the VPC module. They run against a mocked AWS provider,
# so they need no AWS account and cost nothing: `terraform test` in modules/vpc.

mock_provider "aws" {
  # Mocked data sources return random strings by default; IAM resources validate
  # their policy arguments as JSON, so give policy documents a valid JSON body.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name = "test"
  azs  = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

run "creates_one_public_and_one_private_subnet_per_az" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 3 && length(aws_subnet.private) == 3
    error_message = "Expected one public and one private subnet per AZ."
  }
}

run "uses_a_single_nat_gateway_by_default" {
  command = plan

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "Expected exactly one NAT gateway when single_nat_gateway is true."
  }
}

run "uses_one_nat_gateway_per_az_when_requested" {
  command = plan

  variables {
    single_nat_gateway = false
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3
    error_message = "Expected one NAT gateway per AZ when single_nat_gateway is false."
  }
}

run "public_and_private_ranges_do_not_overlap" {
  command = plan

  assert {
    condition     = aws_subnet.public[0].cidr_block == "10.0.0.0/20" && aws_subnet.private[0].cidr_block == "10.0.128.0/20"
    error_message = "Public subnets should use the lower half of the VPC range and private subnets the upper half."
  }
}

run "public_subnets_do_not_auto_assign_public_ips" {
  command = plan

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Public subnets must not auto-assign public IPs."
  }
}

run "rejects_a_single_availability_zone" {
  command = plan

  variables {
    azs = ["us-east-1a"]
  }

  expect_failures = [var.azs]
}
