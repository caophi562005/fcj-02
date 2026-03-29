provider "aws" {
  region = var.region
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"

  name = var.vpc_name
  cidr = var.cidr_block
  azs             = var.availability_zones
  public_subnets  = var.public_subnet_ips
  private_subnets = var.private_subnet_ips

  enable_nat_gateway = true
  single_nat_gateway  = true
  enable_vpn_gateway = false

  public_route_table_tags = {
    Name = "${var.vpc_name}-public-rt"
  }

  private_route_table_tags = {
    Name = "${var.vpc_name}-private-rt"
  }

  public_subnet_tags = {
    Name = "${var.vpc_name}-public"
  }

  private_subnet_tags = {
    Name = "${var.vpc_name}-private"
  }

  tags = {
    Name = var.vpc_name
  }
}
