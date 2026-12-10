# Staging: production-like node pricing, still one NAT gateway.
environment        = "staging"
region             = "us-east-1"
vpc_cidr           = "10.20.0.0/16"
az_count           = 2
single_nat_gateway = true

kubernetes_version     = "1.34"
endpoint_public_access = true
public_access_cidrs    = ["0.0.0.0/0"]

node_instance_types = ["t3.large"]
node_capacity_type  = "ON_DEMAND"
node_desired_size   = 2
node_min_size       = 2
node_max_size       = 4
