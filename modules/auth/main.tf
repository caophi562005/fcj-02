provider "aws" {
  region = var.region
}

module "cognito_user_pool" {
  source  = "lgallard/cognito-user-pool/aws"
  version = "4.0.0"

  user_pool_name = "hr-saas-user-pool"

  username_attributes      = ["email"]
  auto_verified_attributes = ["email"]

  ignore_schema_changes = true

  mfa_configuration = "OFF"

  admin_create_user_config_allow_admin_create_user_only = true

  password_policy = {
    minimum_length                   = 8
    require_lowercase                = true
    require_numbers                  = true
    require_symbols                  = false
    require_uppercase                = true
    temporary_password_validity_days = 7
    password_history_size            = 1
  }

  recovery_mechanisms = [
    {
      name     = "verified_email"
      priority = 1
    }
  ]

  email_configuration = {
    email_sending_account = "COGNITO_DEFAULT"
  }

  schemas = [
    {
      attribute_data_type = "String"
      name                = "email"
      required            = true
      mutable             = true

      string_attribute_constraints = {
        min_length = 0
        max_length = 2048
      }
    }
  ]

  string_schemas = [
    {
      name                = "companyId"
      mutable             = true
      required            = false
      developer_only_attribute = false

      string_attribute_constraints = {
        min_length = 0
        max_length = 256
      }
    },
    {
      name                = "departmentId"
      mutable             = true
      required            = false
      developer_only_attribute = false

      string_attribute_constraints = {
        min_length = 0
        max_length = 256
      }
    },
    {
      name                = "role"
      mutable             = true
      required            = false
      developer_only_attribute = false

      string_attribute_constraints = {
        min_length = 0
        max_length = 256
      }
    }
  ]

  clients = [
    {
      name           = "hr-saas-app-client"
      generate_secret = false

      explicit_auth_flows = [
        "ALLOW_USER_PASSWORD_AUTH",
        "ALLOW_USER_SRP_AUTH",
        "ALLOW_ADMIN_USER_PASSWORD_AUTH",
        "ALLOW_REFRESH_TOKEN_AUTH"
      ]

      supported_identity_providers = ["COGNITO"]

      read_attributes = [
        "email",
        "custom:companyId",
        "custom:departmentId",
        "custom:role"
      ]

      write_attributes = [
        "email",
        "custom:companyId",
        "custom:departmentId",
        "custom:role"
      ]
    }
  ]

  user_groups = [
    {
      name = "SUPER_ADMIN"
    },
    {
      name = "COMPANY_ADMIN"
    },
    {
      name = "MANAGER"
    },
    {
      name = "EMPLOYEE"
    }
  ]

  tags = {
    Name = "hr-saas-user-pool"
  }
}