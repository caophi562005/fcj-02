provider "aws" {
  region = var.region
}

locals {
  ssm_parameters = {
    "/hr-saas/s3/bucket-name" = {
      value       = var.s3_bucket_name
      description = "HR SaaS S3 images bucket name"
    }
    "/hr-saas/rekognition/collection-id" = {
      value       = "hr-saas-faces"
      description = "Rekognition Face Collection ID"
    }
    "/hr-saas/location/geofence-collection" = {
      value       = "hr-saas-geofences"
      description = "Location Service Geofence Collection name"
    }
    "/hr-saas/cognito/user-pool-id" = {
      value       = var.cognito_user_pool_id
      description = "Cognito User Pool ID"
    }
    "/hr-saas/cognito/app-client-id" = {
      value       = var.cognito_app_client_id
      description = "Cognito App Client ID"
    }
  }

  ssm_secure_parameters = {
    "/hr-saas/rekognition/similarity-threshold" = {
      value       = "95"
      description = "Face similarity threshold for auto-approve (%)"
    }
    "/hr-saas/rekognition/review-threshold" = {
      value       = "85"
      description = "Face similarity threshold for pending review (%)"
    }
  }
}

module "ssm_string_parameters" {
  source = "terraform-aws-modules/ssm-parameter/aws"

  for_each = local.ssm_parameters

  name        = each.key
  value       = each.value.value
  description = each.value.description
  type        = "String"
  tier        = "Standard"

  ignore_value_changes = true
}

module "ssm_secure_parameters" {
  source = "terraform-aws-modules/ssm-parameter/aws"

  for_each = local.ssm_secure_parameters

  name        = each.key
  value       = each.value.value
  description = each.value.description
  secure_type = true
  tier        = "Standard"

  ignore_value_changes = true

}

# ---------------------------------------------------------------------------
# Secrets Manager — DB credentials placeholder
# Aurora tạo secret tự động qua manage_master_user_password = true,
# nhưng secret đó không có tên cố định /hr-saas/db/credentials.
# Module này tạo một secret riêng để Lambda có thể tham chiếu theo tên chuẩn.
# Giá trị thực sẽ được cập nhật thủ công hoặc qua rotation Lambda sau khi deploy.
# ---------------------------------------------------------------------------

module "db_credentials_secret" {
  source = "terraform-aws-modules/secrets-manager/aws"

  name        = "/hr-saas/db/credentials"
  description = "Aurora PostgreSQL master credentials for HR SaaS"

  # Placeholder — giá trị thực được cập nhật sau khi Aurora cluster sẵn sàng
  secret_string = jsonencode({
    host     = "PLACEHOLDER_UPDATE_AFTER_AURORA_DEPLOY"
    port     = 5432
    database = "hr_db"
    username = "postgres"
    password = "PLACEHOLDER_UPDATE_AFTER_AURORA_DEPLOY"
  })

  recovery_window_in_days = 7
}
