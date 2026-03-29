output "user_pool_id" {
  description = "Cognito User Pool ID"
  value       = module.cognito_user_pool.id
}

output "app_client_id" {
  description = "Cognito App Client ID"
  value       = module.cognito_user_pool.client_ids[0]
}
