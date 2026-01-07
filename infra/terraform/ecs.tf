resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
  tags = {
    Project = var.project_name
  }
}

data "aws_iam_policy_document" "ecs_task_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ecs_task_execution" {
  name               = "${var.project_name}-ecs-task-exec"
  assume_role_policy = data.aws_iam_policy_document.ecs_task_assume_role.json
  tags = {
    Project = var.project_name
  }
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution_default" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "ecs_task_role" {
  name               = "${var.project_name}-ecs-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_task_assume_role.json
  tags = {
    Project = var.project_name
  }
}

data "aws_iam_policy_document" "ecs_task_secrets_read" {
  statement {
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      aws_secretsmanager_secret.backend_session_secret.arn,
      aws_secretsmanager_secret.backend_database_url.arn,
      aws_secretsmanager_secret.keycloak_admin_password.arn,
      aws_secretsmanager_secret.rds_password.arn
    ]
  }
}

resource "aws_iam_policy" "ecs_task_secrets_read" {
  name   = "${var.project_name}-ecs-secrets-read"
  policy = data.aws_iam_policy_document.ecs_task_secrets_read.json
}

resource "aws_iam_role_policy_attachment" "ecs_task_role_secrets" {
  role       = aws_iam_role.ecs_task_role.name
  policy_arn = aws_iam_policy.ecs_task_secrets_read.arn
}

resource "aws_ecr_repository" "backend" {
  name                 = "${var.project_name}-backend"
  image_tag_mutability = "MUTABLE"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = {
    Project = var.project_name
  }
}

locals {
  backend_container_name  = "backend"
  keycloak_container_name = "keycloak"
}

resource "aws_ecs_task_definition" "backend" {
  family                   = "${var.project_name}-backend"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name  = local.backend_container_name
      image = "${aws_ecr_repository.backend.repository_url}:latest"
      essential = true
      portMappings = [
        { containerPort = 3000, protocol = "tcp" }
      ]
      environment = [
        { name = "KEYCLOAK_URL", value = "http://${aws_lb.keycloak.dns_name}" },
        { name = "KEYCLOAK_REALM", value = "app" },
        { name = "KEYCLOAK_CLIENT_ID", value = "backend" }
      ]
      secrets = [
        { name = "DATABASE_URL", valueFrom = aws_secretsmanager_secret.backend_database_url.arn },
        { name = "SESSION_SECRET", valueFrom = aws_secretsmanager_secret.backend_session_secret.arn }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/${var.project_name}-backend"
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
  tags = {
    Project = var.project_name
  }
}

resource "aws_cloudwatch_log_group" "backend" {
  name              = "/ecs/${var.project_name}-backend"
  retention_in_days = 7
}

resource "aws_ecs_service" "backend" {
  name            = "${var.project_name}-backend"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = 1
  launch_type     = "FARGATE"
  network_configuration {
    subnets         = aws_subnet.private[*].id
    security_groups = [aws_security_group.ecs_tasks.id]
    assign_public_ip = false
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.backend.arn
    container_name   = local.backend_container_name
    container_port   = 3000
  }
  depends_on = [aws_lb_listener.backend_http]
  tags = {
    Project = var.project_name
  }
}

resource "aws_ecs_task_definition" "keycloak" {
  family                   = "${var.project_name}-keycloak"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name  = local.keycloak_container_name
      image = "quay.io/keycloak/keycloak:24.0.4"
      essential = true
      portMappings = [
        { containerPort = 8080, protocol = "tcp" }
      ]
      command = ["start", "--hostname-strict=false"]
      environment = [
        { name = "KC_DB", value = "postgres" },
        { name = "KC_DB_URL_HOST", value = aws_db_instance.postgres.address },
        { name = "KC_DB_URL_DATABASE", value = "postgres" },
        { name = "KC_DB_USERNAME", value = "postgres" },
        { name = "KC_PROXY", value = "edge" },
        { name = "KEYCLOAK_ADMIN", value = "admin" }
      ]
      secrets = [
        { name = "KC_DB_PASSWORD", valueFrom = aws_secretsmanager_secret.rds_password.arn },
        { name = "KEYCLOAK_ADMIN_PASSWORD", valueFrom = aws_secretsmanager_secret.keycloak_admin_password.arn }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/${var.project_name}-keycloak"
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
  tags = {
    Project = var.project_name
  }
}

resource "aws_cloudwatch_log_group" "keycloak" {
  name              = "/ecs/${var.project_name}-keycloak"
  retention_in_days = 7
}

resource "aws_ecs_service" "keycloak" {
  name            = "${var.project_name}-keycloak"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.keycloak.arn
  desired_count   = 1
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = aws_subnet.private[*].id
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = false
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.keycloak.arn
    container_name   = local.keycloak_container_name
    container_port   = 8080
  }
  depends_on = [aws_lb_listener.keycloak_http]
  tags = {
    Project = var.project_name
  }
}
