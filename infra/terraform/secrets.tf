resource "random_string" "session" {
  length  = 32
  upper   = true
  lower   = true
  numeric = true
  special = false
}

resource "random_string" "keycloak_admin" {
  length  = 16
  upper   = true
  lower   = true
  numeric = true
  special = false
}

resource "aws_secretsmanager_secret" "backend_session_secret" {
  name = "${var.project_name}-backend-session"
}

resource "aws_secretsmanager_secret_version" "backend_session_secret" {
  secret_id     = aws_secretsmanager_secret.backend_session_secret.id
  secret_string = random_string.session.result
}

resource "aws_secretsmanager_secret" "backend_database_url" {
  name = "${var.project_name}-backend-dburl"
}

resource "aws_secretsmanager_secret_version" "backend_database_url" {
  secret_id     = aws_secretsmanager_secret.backend_database_url.id
  secret_string = "postgresql://postgres:${var.db_master_password}@${aws_db_instance.postgres.address}:5432/postgres"
}

resource "aws_secretsmanager_secret" "rds_password" {
  name = "${var.project_name}-rds-password"
}

resource "aws_secretsmanager_secret_version" "rds_password" {
  secret_id     = aws_secretsmanager_secret.rds_password.id
  secret_string = var.db_master_password
}

resource "aws_secretsmanager_secret" "keycloak_admin_password" {
  name = "${var.project_name}-keycloak-admin"
}

resource "aws_secretsmanager_secret_version" "keycloak_admin_password" {
  secret_id     = aws_secretsmanager_secret.keycloak_admin_password.id
  secret_string = random_string.keycloak_admin.result
}
