/********************************************************
 * API Gateway
 ********************************************************/

resource "aws_api_gateway_rest_api" "kyo8_portfolio" {
  api_key_source    = "HEADER"
  name              = "kyo8-portfolio-${var.env}"
  put_rest_api_mode = "overwrite"
  endpoint_configuration {
    ip_address_type = "ipv4"
    types           = ["REGIONAL"]
  }
}

/********************************************************
 * API Gateway Stages
 ********************************************************/

resource "aws_api_gateway_stage" "v1" {
  deployment_id = aws_api_gateway_deployment.kyo8_portfolios.id
  rest_api_id   = aws_api_gateway_rest_api.kyo8_portfolio.id
  stage_name    = "v1"
}

/********************************************************
 * API Gateway Custom Domain
 ********************************************************/

resource "aws_api_gateway_domain_name" "api" {
  domain_name              = var.custom_domain_name
  regional_certificate_arn = var.certificate_arn

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

resource "aws_api_gateway_base_path_mapping" "api" {
  api_id      = aws_api_gateway_rest_api.kyo8_portfolio.id
  domain_name = aws_api_gateway_domain_name.api.domain_name
  stage_name  = aws_api_gateway_stage.v1.stage_name
}

/********************************************************
 * API Gateway Deployment
 ********************************************************/

resource "aws_api_gateway_deployment" "kyo8_portfolios" {
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id

  triggers = {
    redeployment = sha1(jsonencode([
      var.deploy_version,
      aws_api_gateway_resource.public_proxy.id,
      aws_api_gateway_method.public_proxy_get.id,
      aws_api_gateway_integration.public_proxy_get.id,
      aws_api_gateway_method.public_proxy_options.id,
      aws_api_gateway_integration.public_proxy_options.id,
      aws_api_gateway_resource.admin_proxy.id,
      aws_api_gateway_method.admin_proxy_post.id,
      aws_api_gateway_integration.admin_proxy_post.id,
      aws_api_gateway_method.admin_proxy_put.id,
      aws_api_gateway_integration.admin_proxy_put.id,
      aws_api_gateway_method.admin_proxy_delete.id,
      aws_api_gateway_integration.admin_proxy_delete.id,
      aws_api_gateway_method.admin_proxy_options.id,
      aws_api_gateway_integration.admin_proxy_options.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

/********************************************************
 * API Gateway Resource: /{proxy+}
 ********************************************************/

resource "aws_api_gateway_resource" "public_proxy" {
  parent_id   = aws_api_gateway_rest_api.kyo8_portfolio.root_resource_id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
  path_part   = "{proxy+}"
}

/********************************************************
 * GET
 ********************************************************/

resource "aws_api_gateway_method" "public_proxy_get" {
  authorization = "NONE"
  http_method   = "GET"
  request_parameters = {
    "method.request.path.proxy" = true
  }
  resource_id = aws_api_gateway_resource.public_proxy.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
}

resource "aws_api_gateway_integration" "public_proxy_get" {
  connection_type         = "INTERNET"
  http_method             = "GET"
  integration_http_method = "POST"
  passthrough_behavior    = "WHEN_NO_MATCH"
  resource_id             = aws_api_gateway_resource.public_proxy.id
  response_transfer_mode  = "BUFFERED"
  rest_api_id             = aws_api_gateway_rest_api.kyo8_portfolio.id
  timeout_milliseconds    = 29000
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:ap-northeast-1:lambda:path/2015-03-31/functions/${var.api_lambda_arn}/invocations"
}

/********************************************************
 * OPTIONS
 ********************************************************/

resource "aws_api_gateway_method" "public_proxy_options" {
  authorization = "NONE"
  http_method   = "OPTIONS"
  request_parameters = {
    "method.request.path.proxy" = true
  }
  resource_id = aws_api_gateway_resource.public_proxy.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
}

resource "aws_api_gateway_integration" "public_proxy_options" {
  connection_type         = "INTERNET"
  http_method             = "OPTIONS"
  integration_http_method = "POST"
  passthrough_behavior    = "WHEN_NO_MATCH"
  resource_id             = aws_api_gateway_resource.public_proxy.id
  response_transfer_mode  = "BUFFERED"
  rest_api_id             = aws_api_gateway_rest_api.kyo8_portfolio.id
  timeout_milliseconds    = 29000
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:ap-northeast-1:lambda:path/2015-03-31/functions/${var.api_lambda_arn}/invocations"
}

/********************************************************
 * API Gateway Resource: /admin/{proxy+}
 ********************************************************/

resource "aws_api_gateway_resource" "admin" {
  parent_id   = aws_api_gateway_rest_api.kyo8_portfolio.root_resource_id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
  path_part   = "admin"
}

resource "aws_api_gateway_resource" "admin_proxy" {
  parent_id   = aws_api_gateway_resource.admin.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
  path_part   = "{proxy+}"
}

/********************************************************
 * API Gateway Authorizer: Cognito User Pools
 ********************************************************/

resource "aws_api_gateway_authorizer" "cognito_kyo8_portfolio" {
  name            = "cognito-kyo8-portfolio-${var.env}"
  identity_source = "method.request.header.Authorization"
  provider_arns   = [var.user_pool_arn]
  rest_api_id     = aws_api_gateway_rest_api.kyo8_portfolio.id
  type            = "COGNITO_USER_POOLS"
}

/********************************************************
 * POST
 ********************************************************/

resource "aws_api_gateway_method" "admin_proxy_post" {
  authorization = "COGNITO_USER_POOLS"
  authorizer_id = aws_api_gateway_authorizer.cognito_kyo8_portfolio.id
  http_method   = "POST"
  request_parameters = {
    "method.request.path.proxy" = true
  }
  resource_id = aws_api_gateway_resource.admin_proxy.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
}

resource "aws_api_gateway_integration" "admin_proxy_post" {
  cache_key_parameters    = ["method.request.path.proxy"]
  connection_type         = "INTERNET"
  http_method             = "POST"
  integration_http_method = "POST"
  passthrough_behavior    = "WHEN_NO_MATCH"
  resource_id             = aws_api_gateway_resource.admin_proxy.id
  response_transfer_mode  = "BUFFERED"
  rest_api_id             = aws_api_gateway_rest_api.kyo8_portfolio.id
  timeout_milliseconds    = 29000
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:ap-northeast-1:lambda:path/2015-03-31/functions/${var.api_lambda_arn}/invocations"
}

/********************************************************
 * PUT
 ********************************************************/

resource "aws_api_gateway_method" "admin_proxy_put" {
  authorization = "COGNITO_USER_POOLS"
  authorizer_id = aws_api_gateway_authorizer.cognito_kyo8_portfolio.id
  http_method   = "PUT"
  request_parameters = {
    "method.request.path.proxy" = true
  }
  resource_id = aws_api_gateway_resource.admin_proxy.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
}

resource "aws_api_gateway_integration" "admin_proxy_put" {
  connection_type         = "INTERNET"
  http_method             = "PUT"
  integration_http_method = "POST"
  passthrough_behavior    = "WHEN_NO_MATCH"
  resource_id             = aws_api_gateway_resource.admin_proxy.id
  response_transfer_mode  = "BUFFERED"
  rest_api_id             = aws_api_gateway_rest_api.kyo8_portfolio.id
  timeout_milliseconds    = 29000
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:ap-northeast-1:lambda:path/2015-03-31/functions/${var.api_lambda_arn}/invocations"
}

/********************************************************
 * DELETE
 ********************************************************/

resource "aws_api_gateway_method" "admin_proxy_delete" {
  authorization = "COGNITO_USER_POOLS"
  authorizer_id = aws_api_gateway_authorizer.cognito_kyo8_portfolio.id
  http_method   = "DELETE"
  request_parameters = {
    "method.request.path.proxy" = true
  }
  resource_id = aws_api_gateway_resource.admin_proxy.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
}

resource "aws_api_gateway_integration" "admin_proxy_delete" {
  cache_key_parameters    = ["method.request.path.proxy"]
  connection_type         = "INTERNET"
  http_method             = "DELETE"
  integration_http_method = "POST"
  passthrough_behavior    = "WHEN_NO_MATCH"
  resource_id             = aws_api_gateway_resource.admin_proxy.id
  response_transfer_mode  = "BUFFERED"
  rest_api_id             = aws_api_gateway_rest_api.kyo8_portfolio.id
  timeout_milliseconds    = 29000
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:ap-northeast-1:lambda:path/2015-03-31/functions/${var.api_lambda_arn}/invocations"
}

/********************************************************
 * OPTIONS
 ********************************************************/

resource "aws_api_gateway_method" "admin_proxy_options" {
  authorization = "NONE"
  http_method   = "OPTIONS"
  request_parameters = {
    "method.request.path.proxy" = true
  }
  resource_id = aws_api_gateway_resource.admin_proxy.id
  rest_api_id = aws_api_gateway_rest_api.kyo8_portfolio.id
}

resource "aws_api_gateway_integration" "admin_proxy_options" {
  connection_type         = "INTERNET"
  http_method             = "OPTIONS"
  integration_http_method = "POST"
  passthrough_behavior    = "WHEN_NO_MATCH"
  resource_id             = aws_api_gateway_resource.admin_proxy.id
  response_transfer_mode  = "BUFFERED"
  rest_api_id             = aws_api_gateway_rest_api.kyo8_portfolio.id
  timeout_milliseconds    = 29000
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:ap-northeast-1:lambda:path/2015-03-31/functions/${var.api_lambda_arn}/invocations"
}
