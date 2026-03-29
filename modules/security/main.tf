provider "aws" {
  region = var.region
}

module "sg_lambda" {
  source  = "terraform-aws-modules/security-group/aws"

  name        = "sg-lambda"
  description = "Security group for Lambda"
  vpc_id      = var.vpc_id

  ingress_rules = []

  egress_rules = ["all-all"]

  tags = {
    Name = "sg-lambda"
  }
}

module "sg_aurora" {
  source  = "terraform-aws-modules/security-group/aws"

  name        = "sg-aurora"
  description = "Security group for Aurora PostgreSQL"
  vpc_id      = var.vpc_id

  computed_ingress_with_source_security_group_id = [
    {
      rule                     = "postgresql-tcp"
      source_security_group_id = module.sg_lambda.security_group_id
    }
  ]
  number_of_computed_ingress_with_source_security_group_id = 1

  egress_rules = []

  tags = {
    Name = "sg-aurora"
  }
}