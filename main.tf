provider "aws" {
  region = "us-east-1"
}

resource "aws_s3_bucket" "insecure_bucket" {
  bucket = "devsecops-gatekeeper-test-bucket-demo"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "insecure_bucket_enc" {
  bucket = aws_s3_bucket.insecure_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = "arn:aws:kms:us-east-1:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab"
    }
  }
}

resource "aws_s3_bucket_versioning" "insecure_bucket_ver" {
  bucket = aws_s3_bucket.insecure_bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_logging" "insecure_bucket_log" {
  bucket        = aws_s3_bucket.insecure_bucket.id
  target_bucket = "devsecops-gatekeeper-access-logs"
  target_prefix = "log/"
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

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
  }
}

resource "aws_s3_bucket_notification" "insecure_bucket_notification" {
  bucket = aws_s3_bucket.insecure_bucket.id
}

resource "aws_s3_bucket_replication_configuration" "insecure_bucket_replication" {
  depends_on = [aws_s3_bucket_versioning.insecure_bucket_ver]
  role       = "arn:aws:iam::123456789012:role/s3-replication-role"
  bucket     = aws_s3_bucket.insecure_bucket.id

  rule {
    id     = "cross-region-replication"
    status = "Enabled"

    destination {
      bucket        = "arn:aws:s3:::devsecops-gatekeeper-replica-bucket"
      storage_class = "STANDARD"
    }
  }
}

resource "aws_security_group" "open_ssh_sg" {
  name        = "restricted-ssh-sg"
  description = "Restrict SSH ingress and egress for hardened security"

  ingress {
    description = "SSH access from approved admin IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["203.0.113.10/32"]
  }

  egress {
    description = "Allow HTTPS outbound to approved CIDR"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["203.0.113.10/32"]
  }
}

resource "aws_network_interface" "attached_eni" {
  subnet_id       = "subnet-0123456789abcdef0"
  security_groups = [aws_security_group.open_ssh_sg.id]
}