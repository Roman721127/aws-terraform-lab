provider "aws" {
  region = "us-east-1"
}

resource "aws_apprunner_service" "hello" {
  service_name = "lab09c-app"

  source_configuration {
    image_repository {
      image_identifier      = "public.ecr.aws/aws-containers/hello-app-runner:latest"
      image_repository_type = "ECR_PUBLIC"
      image_configuration {
        port = "8000"
      }
    }
    auto_deployments_enabled = false
  }

  instance_configuration {
    cpu    = "1024"
    memory = "2048"
  }
}

output "app_url" {
  value = "https://${aws_apprunner_service.hello.service_url}"
}