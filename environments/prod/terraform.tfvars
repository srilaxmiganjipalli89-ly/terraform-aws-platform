# Prod: three AZs, a NAT gateway per AZ and a private-only API endpoint.
environment        = "prod"
region             = "us-east-1"
vpc_cidr           = "10.30.0.0/16"
az_count           = 3
single_nat_gateway = false

kubernetes_version     = "1.34"
endpoint_public_access = false

node_instance_types = ["m6i.large"]
node_capacity_type  = "ON_DEMAND"
node_desired_size   = 3
node_min_size       = 3
node_max_size       = 6
