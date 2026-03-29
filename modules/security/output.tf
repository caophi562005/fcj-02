output "aurora_security_group_id" {
  value = module.sg_aurora.security_group_id
}
output "lambda_security_group_id" {
  value = module.sg_lambda.security_group_id
}
