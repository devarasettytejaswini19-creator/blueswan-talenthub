# Alerts go to this topic. The email is subscribed from CloudShell, so it never appears in the public repo.
resource "aws_sns_topic" "alerts" {
  name = "blueswan-alerts"
}

locals {
  alarms = {
    lambda-errors = { namespace = "AWS/Lambda", metric = "Errors", dimensions = { FunctionName = aws_lambda_function.api.function_name } }
    lambda-throttles = { namespace = "AWS/Lambda", metric = "Throttles", dimensions = { FunctionName = aws_lambda_function.api.function_name } }
    api-5xx = { namespace = "AWS/ApiGateway", metric = "5xx", dimensions = { ApiId = aws_apigatewayv2_api.http.id } }
  }
}

resource "aws_cloudwatch_metric_alarm" "app" {
  for_each            = local.alarms
  alarm_name          = "blueswan-${each.key}"
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_dashboard" "app" {
  dashboard_name = "blueswan"
  dashboard_body = jsonencode({
    widgets = [
      for i, w in [
        { title = "API requests", stat = "Sum", metrics = [["AWS/ApiGateway", "Count", "ApiId", aws_apigatewayv2_api.http.id]] },
        { title = "API errors", stat = "Sum", metrics = [["AWS/ApiGateway", "4xx", "ApiId", aws_apigatewayv2_api.http.id], [".", "5xx", ".", "."]] },
        { title = "API response time (ms, p95)", stat = "p95", metrics = [["AWS/ApiGateway", "Latency", "ApiId", aws_apigatewayv2_api.http.id]] },
        { title = "Lambda errors and throttles", stat = "Sum", metrics = [["AWS/Lambda", "Errors", "FunctionName", aws_lambda_function.api.function_name], [".", "Throttles", ".", "."]] }
        ] : {
        type   = "metric"
        x      = (i % 2) * 12
        y      = floor(i / 2) * 6
        width  = 12
        height = 6
        properties = {
          title   = w.title
          region  = "ap-south-2"
          stat    = w.stat
          period  = 300
          view    = "timeSeries"
          metrics = w.metrics
        }
      }
    ]
  })
}
