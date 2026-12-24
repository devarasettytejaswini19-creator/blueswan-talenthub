locals {
  model_name = "amazon.nova-lite-v1:0"
  # "apac." keeps processing within Asia-Pacific (not only India)
  model_id       = "apac.${local.model_name}"
  bedrock_region = "ap-south-1"
}

resource "aws_dynamodb_table" "candidates" {
  name         = "blueswan-candidates"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "sub"

  attribute {
    name = "sub"
    type = "S"
  }

  point_in_time_recovery { enabled = true }
}

resource "aws_iam_role_policy" "analyzer" {
  name = "resume-analyzer"
  role = aws_iam_role.lambda.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.resumes.arn}/resumes/*"
      },
      {
        Effect   = "Allow"
        Action   = ["dynamodb:GetItem", "dynamodb:PutItem"]
        Resource = aws_dynamodb_table.candidates.arn
      },
      {
        Effect   = "Allow"
        Action   = "bedrock:InvokeModel"
        Resource = "arn:aws:bedrock:${local.bedrock_region}:${data.aws_caller_identity.me.account_id}:inference-profile/${local.model_id}"
      },
      {
        Effect   = "Allow"
        Action   = "bedrock:InvokeModel"
        Resource = "arn:aws:bedrock:*::foundation-model/${local.model_name}"
        Condition = {
          StringLike = {
            "bedrock:InferenceProfileArn" = "arn:aws:bedrock:${local.bedrock_region}:${data.aws_caller_identity.me.account_id}:inference-profile/${local.model_id}"
          }
        }
      }
    ]
  })
}

resource "aws_apigatewayv2_route" "profile" {
  for_each           = toset(["POST /me/analyze", "GET /me/profile", "PUT /me/profile"])
  api_id             = aws_apigatewayv2_api.http.id
  route_key          = each.key
  target             = "integrations/${aws_apigatewayv2_integration.api.id}"
  authorization_type = "JWT"
  authorizer_id      = aws_apigatewayv2_authorizer.jwt.id
}
