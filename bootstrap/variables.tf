variable "region" {
  description = "AWS region for the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "name_prefix" {
  description = "Short project prefix used in resource names."
  type        = string
  default     = "tap"
}

variable "github_owner" {
  description = "GitHub user or organization that owns this repository."
  type        = string
}

variable "github_repo" {
  description = "Name of this repository."
  type        = string
  default     = "terraform-aws-platform"
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false if the AWS account already has one."
  type        = bool
  default     = true
}
