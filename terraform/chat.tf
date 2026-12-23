resource "aws_apigatewayv2_route" "chat" {
  api_id             = aws_apigatewayv2_api.http.id
  route_key          = "POST /chat"
  target             = "integrations/${aws_apigatewayv2_integration.api.id}"
  authorization_type = "JWT"
  authorizer_id      = aws_apigatewayv2_authorizer.jwt.id
}
