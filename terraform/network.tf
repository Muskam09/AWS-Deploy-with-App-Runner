# === По факту вся мережа
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "main-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-central-1a", "us-central-1b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true
}

#
resource "aws_security_group" "apprunner_sg" {
  name        = "apprunner-sg"
  description = "Allow all outbound traffic for App Runner"
  vpc_id      = module.vpc.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "apprunner-sg"
  }
}

# === Група безпеки для БД ====
#
resource "aws_security_group" "rds_sg" {
  name        = "rds-sg"
  description = "Allow Postgres traffic from App Runner"
  vpc_id      = module.vpc.vpc_id

  tags = {
    Name = "rds-sg"
  }
}

resource "aws_security_group_rule" "apprunner_to_rds" {
  type                     = "ingress"
  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  security_group_id        = aws_security_group.rds_sg.id
  source_security_group_id = aws_security_group.apprunner_sg.id
}