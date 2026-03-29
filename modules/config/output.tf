output "db_secret_arn" {
  description = "ARN of the /hr-saas/db/credentials secret in Secrets Manager"
  value       = module.db_credentials_secret.secret_arn
}

output "ssm_parameter_arns" {
  description = "ARNs of all String SSM parameters"
  value       = { for k, v in module.ssm_string_parameters : k => v.ssm_parameter_arn }
}

output "ssm_secure_parameter_arns" {
  description = "ARNs of all SecureString SSM parameters"
  value       = { for k, v in module.ssm_secure_parameters : k => v.ssm_parameter_arn }
}
