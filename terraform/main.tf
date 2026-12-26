terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Bucket and region are passed in by the Jenkinsfile at "terraform init".
  backend "s3" {
    key          = "flask-hello/terraform.tfstate"
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region
}

# Latest Amazon Linux 2023 image
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "web" {
  name_prefix = "flask-hello-"
  description = "Allow HTTP in, all traffic out"

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web" {
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.web.id]

  user_data = <<-SCRIPT
    #!/bin/bash
    set -eux
    dnf install -y docker
    systemctl enable --now docker
    docker run -d --restart unless-stopped -p 80:5000 \
      -e APP_VERSION='${var.app_version}' '${var.image}'
  SCRIPT

  # A new image tag replaces the server, which deploys the new version.
  user_data_replace_on_change = true

  tags = {
    Name = "flask-hello"
  }
}

# Keeps the same public address across deployments
resource "aws_eip" "web" {
  domain   = "vpc"
  instance = aws_instance.web.id
}
