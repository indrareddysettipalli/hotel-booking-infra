variable "name" {
  description = "Prefix used for resource names, e.g. hotel-booking-dev"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "availability_zones" {
  description = "AZs to use. Needs at least 2 because ALB and RDS subnet group need 2 AZs"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "One CIDR per AZ for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "One CIDR per AZ for private subnets"
  type        = list(string)
}

variable "container_port" {
  description = "Port the app container listens on"
  type        = number
}

variable "db_port" {
  description = "Database port"
  type        = number
  default     = 5432
}
