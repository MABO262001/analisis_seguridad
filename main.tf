terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Security Group restringido
resource "aws_security_group" "secure_sg" {
  name        = "${var.project_prefix}-secure-sg"
  description = "SG con acceso restringido"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH restringido"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidrs
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Egreso HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Egreso HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Bucket S3 privado y seguro
resource "aws_s3_bucket" "demo_bucket" {
  bucket = "${var.project_prefix}-demo-${random_id.suffix.hex}"
}

resource "aws_s3_bucket_public_access_block" "demo_bucket_pab" {
  bucket = aws_s3_bucket.demo_bucket.id

  # Bloquear acceso público
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Encriptación del bucket
resource "aws_s3_bucket_server_side_encryption_configuration" "demo_bucket_encryption" {
  bucket = aws_s3_bucket.demo_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Versionado habilitado
resource "aws_s3_bucket_versioning" "demo_bucket_versioning" {
  bucket = aws_s3_bucket.demo_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Política IAM con menor privilegio
data "aws_iam_policy_document" "secure_policy" {
  statement {
    sid    = "S3ReadOnly"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:ListBucket"
    ]
    resources = [
      aws_s3_bucket.demo_bucket.arn,
      "${aws_s3_bucket.demo_bucket.arn}/*"
    ]
  }
}

resource "aws_iam_user" "demo_user" {
  name = "${var.project_prefix}-user"
}

resource "aws_iam_policy" "secure_policy" {
  name   = "${var.project_prefix}-secure-policy"
  policy = data.aws_iam_policy_document.secure_policy.json
}

resource "aws_iam_user_policy_attachment" "attach_secure" {
  user       = aws_iam_user.demo_user.name
  policy_arn = aws_iam_policy.secure_policy.arn
}

# Obtener contraseña de SSM
data "aws_ssm_parameter" "db_password" {
  name            = var.db_password_ssm_path
  with_decryption = true
}

data "aws_ami" "al2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# Instancia EC2 segura
resource "aws_instance" "web" {
  ami           = data.aws_ami.al2.id
  instance_type = "t2.micro"
  subnet_id     = data.aws_subnets.default.ids[0]

  vpc_security_group_ids      = [aws_security_group.secure_sg.id]
  associate_public_ip_address = true

  # Sin contraseñas en user_data
  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    db_password = data.aws_ssm_parameter.db_password.value
  }))

  # IMDSv2 obligatorio
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Volumen cifrado
  root_block_device {
    encrypted = true
  }

  tags = {
    Name = "${var.project_prefix}-web-server"
  }
}

resource "random_id" "suffix" {
  byte_length = 4
}
