# S3 Storage for WebApp Application
# Handles file uploads, content storage, and application assets

# Main application storage bucket
resource "aws_s3_bucket" "app_storage" {
  bucket = "${var.project_name}-${var.environment}-${local.application_name}-storage"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-storage"
    Type = "application-storage"
  })
}

# S3 bucket versioning
resource "aws_s3_bucket_versioning" "app_storage" {
  bucket = aws_s3_bucket.app_storage.id
  versioning_configuration {
    status = var.environment == "prod" ? "Enabled" : "Suspended"
  }
}

# S3 bucket encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "app_storage" {
  bucket = aws_s3_bucket.app_storage.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = module.app_security.effective_database_kms_key_arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

# S3 bucket public access block
resource "aws_s3_bucket_public_access_block" "app_storage" {
  bucket = aws_s3_bucket.app_storage.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 bucket lifecycle configuration
resource "aws_s3_bucket_lifecycle_configuration" "app_storage" {
  bucket = aws_s3_bucket.app_storage.id

  rule {
    id     = "content_lifecycle"
    status = "Enabled"

    # Apply to all objects
    filter {}

    # Transition older versions to IA after 30 days
    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "STANDARD_IA"
    }

    # Transition older versions to Glacier after 90 days
    noncurrent_version_transition {
      noncurrent_days = 90
      storage_class   = "GLACIER"
    }

    # Delete old versions after 365 days
    noncurrent_version_expiration {
      noncurrent_days = 365
    }

    # Clean up incomplete multipart uploads after 7 days
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  # Temporary files cleanup
  rule {
    id     = "temp_files_cleanup"
    status = "Enabled"

    filter {
      prefix = "temp/"
    }

    expiration {
      days = 7
    }
  }

  # Analytics and logs cleanup
  rule {
    id     = "logs_cleanup"
    status = "Enabled"

    filter {
      prefix = "logs/"
    }

    expiration {
      days = var.environment == "prod" ? 90 : 30
    }
  }
}

# S3 bucket CORS configuration for web uploads
resource "aws_s3_bucket_cors_configuration" "app_storage" {
  bucket = aws_s3_bucket.app_storage.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "POST", "PUT", "DELETE", "HEAD"]
    allowed_origins = [
      "https://${var.domain_name}",
      var.environment != "prod" ? "http://localhost:3001" : ""
    ]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

# S3 bucket policy for application access
data "aws_iam_policy_document" "app_storage_policy" {
  # Allow ECS tasks to read/write to the bucket
  statement {
    sid    = "AllowECSTaskAccess"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = [aws_iam_role.ecs_task_role.arn]
    }

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:ListBucket"
    ]

    resources = [
      aws_s3_bucket.app_storage.arn,
      "${aws_s3_bucket.app_storage.arn}/*"
    ]
  }

  # Allow CloudFront to read objects (if CDN is used)
  dynamic "statement" {
    for_each = var.enable_cloudfront ? [1] : []
    content {
      sid    = "AllowCloudFrontAccess"
      effect = "Allow"

      principals {
        type        = "Service"
        identifiers = ["cloudfront.amazonaws.com"]
      }

      actions = [
        "s3:GetObject"
      ]

      resources = [
        "${aws_s3_bucket.app_storage.arn}/public/*"
      ]

      condition {
        test     = "StringEquals"
        variable = "AWS:SourceArn"
        values   = [aws_cloudfront_distribution.app_cdn[0].arn]
      }
    }
  }
}

resource "aws_s3_bucket_policy" "app_storage" {
  bucket = aws_s3_bucket.app_storage.id
  policy = data.aws_iam_policy_document.app_storage_policy.json
}

# CloudFront distribution for S3 content delivery (optional)
resource "aws_cloudfront_origin_access_control" "app_storage" {
  count = var.enable_cloudfront ? 1 : 0

  name                              = "${local.name_base}-s3-oac"
  description                       = "OAC for WebApp S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "app_cdn" {
  count = var.enable_cloudfront ? 1 : 0

  origin {
    domain_name              = aws_s3_bucket.app_storage.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.app_storage[0].id
    origin_id                = "S3-${aws_s3_bucket.app_storage.bucket}"
    origin_path              = "/public"
  }

  enabled             = true
  is_ipv6_enabled     = true
  comment             = "WebApp CDN for static assets"
  default_root_object = "index.html"

  # Cache behavior for static assets
  default_cache_behavior {
    allowed_methods        = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.app_storage.bucket}"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    min_ttl                = 0
    default_ttl            = 86400    # 1 day
    max_ttl                = 31536000 # 1 year
  }

  # Cache behavior for user uploads (shorter TTL)
  ordered_cache_behavior {
    path_pattern           = "/uploads/*"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.app_storage.bucket}"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 3600  # 1 hour
    max_ttl     = 86400 # 1 day
  }

  price_class = var.environment == "prod" ? "PriceClass_All" : "PriceClass_100"

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-cdn"
  })
}

# S3 bucket notification for processing uploaded files (optional)
resource "aws_s3_bucket_notification" "app_storage_notification" {
  count  = var.enable_s3_notifications ? 1 : 0
  bucket = aws_s3_bucket.app_storage.id

  # Notify on file uploads to process them
  eventbridge = true

  # You can also add SQS or Lambda notifications here
  # queue {
  #   queue_arn = aws_sqs_queue.file_processing_queue.arn
  #   events    = ["s3:ObjectCreated:*"]
  #   filter_prefix = "uploads/"
  # }
}

# CloudWatch metrics for S3 bucket
resource "aws_s3_bucket_metric" "app_storage_metrics" {
  bucket = aws_s3_bucket.app_storage.id
  name   = "EntireBucket"
}

# Store S3 configuration in Parameter Store for application use
resource "aws_ssm_parameter" "s3_bucket_name" {
  name        = "/${var.project_name}/${var.environment}/${local.application_name}/s3-bucket-name"
  type        = "String"
  value       = aws_s3_bucket.app_storage.bucket
  description = "S3 bucket name for WebApp application storage"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-s3-bucket-name"
  })
}

resource "aws_ssm_parameter" "s3_bucket_region" {
  name        = "/${var.project_name}/${var.environment}/${local.application_name}/s3-bucket-region"
  type        = "String"
  value       = aws_s3_bucket.app_storage.region
  description = "S3 bucket region for WebApp application storage"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-s3-bucket-region"
  })
}

# CDN domain parameter (if enabled)
resource "aws_ssm_parameter" "cdn_domain" {
  count = var.enable_cloudfront ? 1 : 0

  name        = "/${var.project_name}/${var.environment}/${local.application_name}/cdn-domain"
  type        = "String"
  value       = aws_cloudfront_distribution.app_cdn[0].domain_name
  description = "CloudFront CDN domain for WebApp application"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-cdn-domain"
  })
}
