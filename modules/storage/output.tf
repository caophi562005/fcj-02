output "s3_images_arn" {
  value = module.images_bucket.s3_bucket_arn
}

output "s3_images_bucket_name" {
  value = module.images_bucket.s3_bucket_id
}

output "rekognition_collection_arn" {
  value = aws_rekognition_collection.hr_saas_faces.arn
}

output "location_geofence_collection_arn" {
  value = aws_location_geofence_collection.hr_saas_geofences.collection_arn
}
