provider "aws" {
  region = "ap-south-1"
}

resource "aws_s3_bucket" "insecure_bucket" {
  bucket = "devsecops-gatekeeper-test-bucket-demo"
}

resource "aws_s3_bucket_versioning" "insecure_bucket_versioning" {
  bucket = aws_s3_bucket.insecure_bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_logging" "insecure_bucket_logging" {
  bucket = aws_s3_bucket.insecure_bucket.id

  target_bucket = aws_s3_bucket.insecure_bucket.id
  target_prefix = "logs/"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "insecure_bucket_encryption" {
  bucket = aws_s3_bucket.insecure_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "insecure_bucket_pab" {
  bucket = aws_s3_bucket.insecure_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "insecure_bucket_lifecycle" {
  bucket = aws_s3_bucket.insecure_bucket.id

  rule {
    id     = "archive-old-objects"
    status = "Enabled"

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
  }
}

resource "aws_s3_bucket_notification" "insecure_bucket_notification" {
  bucket = aws_s3_bucket.insecure_bucket.id
}

resource "aws_security_group" "open_ssh_sg" {
  name        = "allow-ssh-world"
  description = "Restricted SSH access for security gate verification"

  ingress {
    description = "SSH from specific IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["192.0.2.10/32"]
  }

  egress {
    description = "Outbound HTTPS traffic to internal subnet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/8"]
  }
}

resource "aws_network_interface" "gatekeeper_eni" {
  subnet_id       = "subnet-00000000"
  security_groups = [aws_security_group.open_ssh_sg.id]
}