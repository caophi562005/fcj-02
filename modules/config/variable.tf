variable "region" {
  type = string
}

variable "s3_bucket_name" {
  type        = string
  description = "Name of the HR SaaS S3 images bucket"
}

variable "cognito_user_pool_id" {
  type        = string
  description = "Cognito User Pool ID"
}

variable "cognito_app_client_id" {
  type        = string
  description = "Cognito App Client ID"
}
