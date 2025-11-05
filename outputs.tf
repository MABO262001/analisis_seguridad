output "bucket_name" {
  description = "Nombre del bucket S3 creado"
  value       = aws_s3_bucket.demo_bucket.bucket
}

# IP marcada como sensible
output "instance_public_ip" {
  description = "IP pública de la instancia"
  value       = aws_instance.web.public_ip
  sensitive   = true # Información sensible protegida
}

# Output del usuario IAM
output "iam_user_name" {
  description = "Nombre del usuario IAM creado"
  value       = aws_iam_user.demo_user.name
}
