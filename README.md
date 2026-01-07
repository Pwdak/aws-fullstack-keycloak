# AWS App avec Keycloak

## Architecture
- Frontend statique sur Amazon S3, consommé par le navigateur
- Backend Node.js (Express) sur Amazon ECS Fargate derrière un Application Load Balancer (ALB)
- Keycloak sur Amazon ECS Fargate derrière un ALB dédié
- Base de données Amazon RDS for PostgreSQL en subnets privés
- Secrets (SESSION_SECRET, DATABASE_URL, KEYCLOAK_ADMIN_PASSWORD) stockés dans AWS Secrets Manager
- Réseau isolé via Amazon VPC, subnets publics (ALB) et privés (ECS, RDS)

![Architecture](docs/architecture.svg)

## Flux
- Le client charge le frontend S3
- Le frontend appelle l’API via l’ALB Backend
- Authentification via Keycloak (ALB Keycloak)
- Backend et Keycloak accèdent à RDS en privé
- Les tâches ECS lisent les secrets nécessaires via IAM

## Déploiement
- Local: `docker-compose up --build`
- Cloud:
  - Terraform: `infra/terraform`
  - CI/CD: GitHub Actions pour build/push ECR et déploiement ECS, sync S3

## Services AWS
- Amazon S3, Amazon ECS Fargate, Application Load Balancer, Amazon RDS (Postgres), AWS Secrets Manager, Amazon VPC, Amazon CloudWatch Logs
