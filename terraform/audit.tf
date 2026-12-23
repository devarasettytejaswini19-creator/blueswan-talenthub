resource "aws_dynamodb_table" "audit" {
  name         = "blueswan-audit"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "log"
  range_key    = "at"

  attribute {
    name = "log"
    type = "S"
  }

  attribute {
    name = "at"
    type = "S"
  }

  point_in_time_recovery { enabled = true }
  deletion_protection_enabled = true
}

# The app can add and read entries, but cannot change or delete them
resource "aws_iam_role_policy" "audit" {
  name = "audit-log"
  role = aws_iam_role.lambda.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem", "dynamodb:Query"]
        Resource = aws_dynamodb_table.audit.arn
      },
      {
        Effect   = "Deny"
        Action   = ["dynamodb:UpdateItem", "dynamodb:DeleteItem", "dynamodb:BatchWriteItem"]
        Resource = aws_dynamodb_table.audit.arn
      }
    ]
  })
}

resource "aws_apigatewayv2_route" "audit" {
  api_id             = aws_apigatewayv2_api.http.id
  route_key          = "GET /audit"
  target             = "integrations/${aws_apigatewayv2_integration.api.id}"
  authorization_type = "JWT"
  authorizer_id      = aws_apigatewayv2_authorizer.jwt.id
}
