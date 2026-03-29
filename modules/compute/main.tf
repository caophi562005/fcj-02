provider "aws" {
  region = var.region
}

data "aws_caller_identity" "current" {}

module "lambda_iam_role" {
  source = "terraform-aws-modules/lambda/aws"

  create_package  = false
  create_function = false
  create_role     = true

  role_name        = "hr-saas-lambda-role"
  role_description = "Execution role for HR SaaS Lambda functions"

  attach_policies    = true
  number_of_policies = 1
  policies = [
    "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
  ]

  attach_policy_json = true
  policy_name        = "hr-saas-lambda-inline-policy"

  policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "S3CompaniesPrefix"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${var.s3_images_arn}/companies/*"
      },
      {
        Sid    = "RekognitionCollection"
        Effect = "Allow"
        Action = [
          "rekognition:IndexFaces",
          "rekognition:SearchFacesByImage",
          "rekognition:DeleteFaces"
        ]
        Resource = var.rekognition_collection_arn
      },
      {
        Sid    = "LocationGeofence"
        Effect = "Allow"
        Action = [
          "geo:PutGeofence",
          "geo:GetGeofence",
          "geo:DeleteGeofence",
          "geo:BatchEvaluateGeofences"
        ]
        Resource = var.location_geofence_collection_arn
      },
      {
        Sid    = "SecretsManager"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:/hr-saas/*"
      },
      {
        Sid    = "SSMParameters"
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters"
        ]
        Resource = "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:parameter/hr-saas/*"
      }
    ]
  })

  role_tags = {
    Name = "hr-saas-lambda-role"
  }
}
