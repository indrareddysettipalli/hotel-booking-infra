variable "name" {
  description = "Prefix used for resource names"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets for the DB subnet group"
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "Security group for RDS (only allows ECS)"
  type        = string
}

variable "engine_version" {
  description = "Postgres major version"
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "RDS instance size"
  type        = string
}

variable "allocated_storage" {
  description = "Starting storage in GB"
  type        = number
}

variable "max_allocated_storage" {
  description = "Storage autoscaling limit in GB"
  type        = number
}

variable "db_name" {
  description = "Name of the database created on the instance"
  type        = string
}

variable "db_username" {
  description = "Master username"
  type        = string
}

variable "db_port" {
  description = "Database port"
  type        = number
  default     = 5432
}

variable "multi_az" {
  description = "Run a standby in a second AZ"
  type        = bool
}

variable "backup_retention_period" {
  description = "How many days to keep automated backups (1-35)"
  type        = number

  validation {
    condition     = var.backup_retention_period >= 1 && var.backup_retention_period <= 35
    error_message = "backup_retention_period must be between 1 and 35 days."
  }
}

variable "deletion_protection" {
  description = "Block deleting the DB from console/terraform"
  type        = bool
}

variable "skip_final_snapshot" {
  description = "If false, a final snapshot is taken when the DB is deleted"
  type        = bool
}
