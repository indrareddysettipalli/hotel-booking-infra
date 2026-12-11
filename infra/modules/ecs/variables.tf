variable "name" {
  description = "Prefix used for resource names"
  type        = string
}

variable "aws_region" {
  description = "Region, used for the CloudWatch logs config"
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  description = "Subnets for the ALB"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Subnets for the ECS tasks"
  type        = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "ecs_security_group_id" {
  type = string
}

variable "alb_deletion_protection" {
  description = "Protect the ALB from being deleted"
  type        = bool
  default     = false
}

variable "container_name" {
  type    = string
  default = "app"
}

variable "container_image" {
  description = "Docker image to run"
  type        = string
}

variable "container_port" {
  type = number
}

variable "health_check_path" {
  type    = string
  default = "/"
}

variable "task_cpu" {
  description = "Fargate CPU units (256 = 0.25 vCPU)"
  type        = number
}

variable "task_memory" {
  description = "Fargate memory in MB"
  type        = number
}

variable "desired_count" {
  description = "Number of running tasks"
  type        = number
}

variable "log_retention_days" {
  type = number
}

variable "db_host" {
  type = string
}

variable "db_port" {
  type = number
}

variable "db_name" {
  type = string
}

variable "db_secret_arn" {
  description = "Secrets Manager ARN with the DB username and password"
  type        = string
}
