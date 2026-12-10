variable "name_prefix" {
  description = "Prefix for the IAM role names."
  type        = string
}

variable "github_owner" {
  description = "GitHub user or organization that owns the repository."
  type        = string
}

variable "github_repo" {
  description = "Repository name, without the owner."
  type        = string
}

variable "environments" {
  description = "GitHub environment names whose deployment jobs may assume the apply role."
  type        = list(string)
  default     = ["dev", "staging", "prod"]
}

variable "state_bucket_arn" {
  description = "ARN of the S3 bucket holding Terraform state. The plan role gets lock file access to it."
  type        = string
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false if the account already has one."
  type        = bool
  default     = true
}

variable "plan_policy_arns" {
  description = "Managed policies for the read-only plan role used on pull requests."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
}

variable "apply_policy_arns" {
  description = "Managed policies for the apply role. AdministratorAccess keeps the demo simple; scope this down for real workloads."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/AdministratorAccess"]
}

variable "tags" {
  description = "Extra tags applied to every resource."
  type        = map(string)
  default     = {}
}
