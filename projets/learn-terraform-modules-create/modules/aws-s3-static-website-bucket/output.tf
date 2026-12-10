output "arn" {
  description = "ARN du bucket"
  value = aws_s3_bucket.s3_bucket.arn
}

output "name" {
    description = "Nom du bucket (id)"
    value = aws_s3_bucket.s3_bucket.id  
}

output "domain" {
  description = "Nom de domaine du bucket"
  value = aws_s3_bucket_website_configuration.s3_bucket.website_domain
}