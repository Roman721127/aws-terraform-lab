provider "aws" {
  region = "us-east-1"
}

resource "random_id" "id" {
  byte_length = 4
}

resource "aws_s3_bucket" "lab_bucket" {
  bucket              = "aws-lab7-storage-${random_id.id.hex}"
  object_lock_enabled = true 
  force_destroy       = true
}

resource "aws_s3_bucket_lifecycle_configuration" "lab_lifecycle" {
  bucket = aws_s3_bucket.lab_bucket.id
  rule {
    id     = "MoveToIA"
    status = "Enabled"
    transition {
      days          = 30
      storage_class = "STANDARD_IA" 
    }
  }
}

resource "aws_s3_bucket_object_lock_configuration" "lab_lock" {
  bucket = aws_s3_bucket.lab_bucket.id
  rule {
    default_retention {
      mode = "COMPLIANCE"
      days = 180
    }
  }
}

resource "aws_vpc" "main" {
  cidr_block = "10.70.0.0/16"
}

resource "aws_vpc_endpoint" "s3_endpoint" {
  vpc_id       = aws_vpc.main.id
  service_name = "com.amazonaws.us-east-1.s3"
}

resource "aws_s3_bucket_policy" "restrict_to_vpc" {
  bucket = aws_s3_bucket.lab_bucket.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = ["s3:GetObject", "s3:PutObject"]
        Effect    = "Deny"
        Resource  = [
          "${aws_s3_bucket.lab_bucket.arn}/*"
        ]
        Condition = {
          StringNotEquals = {
            "aws:SourceVpce" = aws_vpc_endpoint.s3_endpoint.id
          }
        }
        Principal = "*"
      }
    ]
  })
  
  depends_on = [
    aws_s3_bucket_lifecycle_configuration.lab_lifecycle,
    aws_s3_bucket_object_lock_configuration.lab_lock
  ]
}

output "bucket_name" {
  value = aws_s3_bucket.lab_bucket.bucket
}