output "state_bucket" {
  description = "Store as the TF_STATE_BUCKET repository variable."
  value       = aws_s3_bucket.state.bucket
}

output "plan_role_arn" {
  description = "Store as the AWS_PLAN_ROLE_ARN repository variable."
  value       = module.github_oidc.plan_role_arn
}

output "apply_role_arn" {
  description = "Store as the AWS_APPLY_ROLE_ARN repository variable."
  value       = module.github_oidc.apply_role_arn
}
