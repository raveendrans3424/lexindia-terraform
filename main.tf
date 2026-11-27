terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = var.aws_region
}

# ─── Latest Ubuntu 22.04 LTS AMI ───────────────────────────────────────────
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ─── Security Group ────────────────────────────────────────────────────────
resource "aws_security_group" "legal_api_sg" {
  name        = "lexindia-api-sg"
  description = "Security group for LEXINDIA Backend"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "FastAPI direct"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "lexindia-api-sg" }
}

# ─── Key Pair ──────────────────────────────────────────────────────────────
resource "aws_key_pair" "legal_key" {
  key_name   = var.key_pair_name
  public_key = file(var.public_key_path)
}

# ─── EC2 Instance ──────────────────────────────────────────────────────────
resource "aws_instance" "lexindia_backend" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t2.micro"
  key_name               = aws_key_pair.legal_key.key_name
  vpc_security_group_ids = [aws_security_group.legal_api_sg.id]

  root_block_device {
    volume_size = 25
    volume_type = "gp2"
    tags        = { Name = "lexindia-root-volume" }
  }

  user_data = templatefile("${path.module}/user_data.sh", {
    db_password         = var.db_password
    jwt_secret          = var.jwt_secret
    file_encryption_key = var.file_encryption_key
    groq_api_key        = var.groq_api_key
    gemini_api_key      = var.gemini_api_key
    indian_kanoon_key   = var.indian_kanoon_key
    aws_access_key      = var.s3_access_key
    aws_secret_key      = var.s3_secret_key
    aws_s3_bucket       = var.s3_bucket_name
    domain              = var.domain
  })

  tags = { Name = "lexindia-backend" }
}

# ─── Elastic IP ────────────────────────────────────────────────────────────
resource "aws_eip" "lexindia_eip" {
  instance = aws_instance.lexindia_backend.id
  domain   = "vpc"
  tags     = { Name = "lexindia-eip" }
}
