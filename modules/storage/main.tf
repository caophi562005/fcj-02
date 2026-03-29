provider "aws" {
  region = var.region
}

data "aws_caller_identity" "current" {}

module "images_bucket" {
  source = "terraform-aws-modules/s3-bucket/aws"

  bucket = "hr-saas-images-${data.aws_caller_identity.current.account_id}-${var.region}"

  control_object_ownership = true
  object_ownership         = "BucketOwnerEnforced"

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  versioning = {
    enabled = true
  }

  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "AES256"
      }
    }
  }

  attach_deny_insecure_transport_policy = true

  tags = {
    Name = "hr-saas-images"
  }
}

resource "aws_rekognition_collection" "hr_saas_faces" {
  collection_id = "hr-saas-faces"

  tags = {
    Name = "hr-saas-faces"
  }
}

resource "aws_location_geofence_collection" "hr_saas_geofences" {
  collection_name = "hr-saas-geofences"
}

module "aurora" {
  source = "terraform-aws-modules/rds-aurora/aws"

  name           = "hr-saas-aurora"
  engine         = "aurora-postgresql"
  engine_version = "17.7"

  # Serverless v2 — engine_mode phải là "provisioned" (default), KHÔNG dùng "serverless" (đó là v1)
  instances = {
    writer = {
      publicly_accessible = false
    }
  }

  serverlessv2_scaling_configuration = {
    min_capacity = 0.5
    max_capacity = 2
  }

  database_name = "hr_db"

  master_username               = "postgres"
  manage_master_user_password   = true
  master_user_secret_kms_key_id = null

  storage_type = "aurora-iopt1"

  network_type = "IPV4"

  vpc_id                 = var.vpc_id
  subnets                = var.private_subnet_ips
  create_db_subnet_group = true
  db_subnet_group_name   = "hr-saas-db-subnet-group"

  vpc_security_group_ids = [var.aurora_security_group_id]

  storage_encrypted = true

  backup_retention_period = 7

  apply_immediately = true

  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = {
    Name = "hr-saas-aurora"
  }
}
