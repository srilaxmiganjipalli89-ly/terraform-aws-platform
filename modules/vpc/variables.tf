variable "name" {
  description = "Name prefix for every resource in this VPC."
  type        = string
}

variable "cidr_block" {
  description = "IPv4 CIDR block for the VPC. Split into /20 subnets (public in the lower half, private in the upper half)."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.cidr_block)) && tonumber(split("/", var.cidr_block)[1]) <= 16
    error_message = "cidr_block must be a valid IPv4 CIDR of /16 or larger."
  }
}

variable "azs" {
  description = "Availability zones to spread subnets across. At least two, at most eight."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2 && length(var.azs) <= 8
    error_message = "Provide between 2 and 8 availability zones for high availability."
  }
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway (cheaper, for dev) instead of one per AZ (resilient, for prod)."
  type        = bool
  default     = true
}

variable "cluster_name" {
  description = "EKS cluster name used to tag subnets for load balancer discovery. Leave empty if no cluster uses this VPC."
  type        = string
  default     = ""
}

variable "enable_flow_logs" {
  description = "Send VPC flow logs to CloudWatch Logs."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "Retention in days for the flow log group."
  type        = number
  default     = 365
}

variable "flow_log_kms_key_arn" {
  description = "Optional KMS key ARN to encrypt the flow log group. Null uses CloudWatch default encryption."
  type        = string
  default     = null
}

variable "tags" {
  description = "Extra tags applied to every resource."
  type        = map(string)
  default     = {}
}
