provider "aws" {
  region = var.region
}

module "network" {
  source             = "./modules/networking"
  region             = var.region
  availability_zones = var.availability_zones
  cidr_block         = var.cidr_block
  public_subnet_ips  = var.public_subnet_ips
  private_subnet_ips = var.private_subnet_ips
  vpc_name           = var.vpc_name
}

module "monitoring" {
  source = "./modules/monitoring"
  region = var.region
  vpc_id = module.network.vpc_id
}

module "security" {
  source = "./modules/security"
  region = var.region
  vpc_id = module.network.vpc_id
}

module "auth" {
  source = "./modules/auth"
  region = var.region
}

module "storage" {
  source                   = "./modules/storage"
  region                   = var.region
  vpc_id                   = module.network.vpc_id
  private_subnet_ips       = module.network.private_subnets
  aurora_security_group_id = module.security.aurora_security_group_id
  lambda_security_group_id = module.security.lambda_security_group_id
}

module "compute" {
  source                           = "./modules/compute"
  region                           = var.region
  s3_images_arn                    = module.storage.s3_images_arn
  rekognition_collection_arn       = module.storage.rekognition_collection_arn
  location_geofence_collection_arn = module.storage.location_geofence_collection_arn
}

module "config" {
  source = "./modules/config"
  region = var.region

  s3_bucket_name        = module.storage.s3_images_bucket_name
  cognito_user_pool_id  = module.auth.user_pool_id
  cognito_app_client_id = module.auth.app_client_id
}
