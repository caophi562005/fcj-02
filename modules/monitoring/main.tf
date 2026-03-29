provider "aws" {
  region = var.region
}

module "vpc_flow_logs_policy" {
  source = "terraform-aws-modules/iam/aws//modules/iam-policy"

  name        = "hr-saas-vpc-flow-logs-policy"
  path        = "/"
  description = "Policy for VPC Flow Logs to write to CloudWatch Logs"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "*"
      }
    ]
  })
}

module "vpc_flow_logs_role" {
  source = "terraform-aws-modules/iam/aws//modules/iam-role"

  name = "hr-saas-vpc-flow-logs-role"

  trust_policy_permissions = {
    VPCFlowLogsAssumeRole = {
      actions = [
        "sts:AssumeRole"
      ]
      principals = [
        {
          type = "Service"
          identifiers = [
            "vpc-flow-logs.amazonaws.com"
          ]
        }
      ]
    }
  }

  policies = {
    vpc_flow_logs = module.vpc_flow_logs_policy.arn
  }
}

resource "aws_cloudwatch_log_group" "hr_saas_log_group" {
  name              = "/aws/vpc/hr-saas-flowlogs"
  retention_in_days = 30

  tags = {
    Name = "hr-saas-flowlogs"
  }
}

resource "aws_flow_log" "this" {
  vpc_id               = var.vpc_id
  traffic_type         = "ALL"
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.hr_saas_log_group.arn
  iam_role_arn         = module.vpc_flow_logs_role.arn
}