data "aws_caller_identity" "me" {}

resource "aws_s3_bucket" "resumes" {
  bucket = "blueswan-resumes-${data.aws_caller_identity.me.account_id}"
}

resource "aws_s3_bucket_public_access_block" "resumes" {
  bucket                  = aws_s3_bucket.resumes.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "resumes" {
  bucket = aws_s3_bucket.resumes.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}

resource "aws_s3_bucket_versioning" "resumes" {
  bucket = aws_s3_bucket.resumes.id
  versioning_configuration { status = "Enabled" }
}

# Retention from the requirements: 12 months
resource "aws_s3_bucket_lifecycle_configuration" "resumes" {
  bucket     = aws_s3_bucket.resumes.id
  depends_on = [aws_s3_bucket_versioning.resumes]

  rule {
    id     = "retention"
    status = "Enabled"
    filter {}
    expiration { days = 365 }
    noncurrent_version_expiration { noncurrent_days = 30 }
  }
}

# Refuse any request that is not HTTPS
resource "aws_s3_bucket_policy" "resumes" {
  bucket     = aws_s3_bucket.resumes.id
  depends_on = [aws_s3_bucket_public_access_block.resumes]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.resumes.arn, "${aws_s3_bucket.resumes.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
}

# Least privilege: the Lambda can only add resumes
resource "aws_iam_role_policy" "upload" {
  name = "resume-upload"
  role = aws_iam_role.lambda.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "s3:PutObject"
      Resource = "${aws_s3_bucket.resumes.arn}/resumes/*"
    }]
  })
}

resource "aws_apigatewayv2_route" "resume_url" {
  api_id             = aws_apigatewayv2_api.http.id
  route_key          = "POST /me/resume-url"
  target             = "integrations/${aws_apigatewayv2_integration.api.id}"
  authorization_type = "JWT"
  authorizer_id      = aws_apigatewayv2_authorizer.jwt.id
}

output "resume_bucket" { value = aws_s3_bucket.resumes.bucket }
