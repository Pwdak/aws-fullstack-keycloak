output "frontend_bucket" {
  value = aws_s3_bucket.frontend.bucket
}

output "backend_alb_dns" {
  value = aws_lb.backend.dns_name
}

output "keycloak_alb_dns" {
  value = aws_lb.keycloak.dns_name
}

output "ecr_backend_repository_url" {
  value = aws_ecr_repository.backend.repository_url
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecs_backend_service_name" {
  value = aws_ecs_service.backend.name
}
