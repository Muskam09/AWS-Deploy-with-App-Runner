# ==== ECR для фронту ====
resource "aws_ecr_repository" "frontend" {
  name                 = "frontend_ecr"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}
# ==== ECR для беку ====
resource "aws_ecr_repository" "backend" {
  name                 = "backend_ecr"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

# ==== IAM-роль, яка дозволяє App Runner читати з ECR ====
resource "aws_iam_role" "apprunner_ecr_role" {
  name = "apprunner-ecr-access-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "build.apprunner.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      },
    ]
  })
}
resource "aws_iam_role_policy_attachment" "apprunner_ecr_policy" {
  role       = aws_iam_role.apprunner_ecr_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess"
}

# ==== App runner для беку ====
resource "aws_apprunner_service" "backend-apprunner" {
  service_name = "backend-apprunner-service"

  source_configuration {
    image_repository {
      image_configuration {
        port = "8000"
      }
      image_identifier      = "${aws_ecr_repository.backend.repository_url}:latest"
      image_repository_type = "ECR"
    }
    authentication_configuration {
      access_role_arn = aws_iam_role.apprunner_ecr_role.arn
    }
    auto_deployments_enabled = true
  }

  depends_on = [aws_ecr_repository.backend]

  tags = {
    Name = "backend-apprunner-service"
  }
}

# ==== App runner для фронту ====
resource "aws_apprunner_service" "frontend-apprunner" {
  service_name = "frontend-apprunner-service"

  source_configuration {
    image_repository {
      image_configuration {
        port = "3000"
      }
      image_identifier      = "${aws_ecr_repository.frontend.repository_url}:latest"
      image_repository_type = "ECR"
    }
    authentication_configuration {
      access_role_arn = aws_iam_role.apprunner_ecr_role.arn
    }
    auto_deployments_enabled = true
  }

  depends_on = [aws_ecr_repository.frontend]

  tags = {
    Name = "frontend-apprunner-service"
  }
}

# ==== БД ====

module "db" {
  source = "terraform-aws-modules/rds/aws"

  identifier = "mydb"

  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  family               = "postgres15"

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password
  port     = 5432

  multi_az            = false # Встановіть true для production
  publicly_accessible = false # База даних повинна бути приватною

  create_db_subnet_group = true
  subnet_ids             = module.vpc.private_subnets

  vpc_security_group_ids = [aws_security_group.rds_sg.id]

  skip_final_snapshot = true
}