# Dev: cheapest shape that still exercises every module.
environment        = "dev"
region             = "us-east-1"
vpc_cidr           = "10.10.0.0/16"
az_count           = 2
single_nat_gateway = true

kubernetes_version     = "1.34"
endpoint_public_access = true

# Replace with your own IP, for example ["203.0.113.10/32"], before applying.
public_access_cidrs = ["0.0.0.0/0"]

node_instance_types = ["t3.medium"]
node_capacity_type  = "SPOT"
node_desired_size   = 2
node_min_size       = 1
node_max_size       = 3
