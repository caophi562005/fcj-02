variable "region" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "private_subnet_ips" {
  type        = list(string)
  description = "List of private subnet IPs CIDR"
}

variable "aurora_security_group_id" {
  type = string
}

variable "lambda_security_group_id" {
  type = string
}
