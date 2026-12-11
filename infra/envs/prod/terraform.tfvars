aws_region  = "ap-south-1"
project     = "hotel-booking"
environment = "prod"

vpc_cidr             = "10.20.0.0/16"
availability_zones   = ["ap-south-1a", "ap-south-1b"]
public_subnet_cidrs  = ["10.20.1.0/24", "10.20.2.0/24"]
private_subnet_cidrs = ["10.20.11.0/24", "10.20.12.0/24"]

container_image         = "public.ecr.aws/nginx/nginx:stable"
container_port          = 80
task_cpu                = 512
task_memory             = 1024
desired_count           = 2
log_retention_days      = 30
alb_deletion_protection = true

db_name                    = "hotel_db"
db_username                = "hotel_admin"
db_instance_class          = "db.m6g.large"
db_allocated_storage       = 100
db_max_allocated_storage   = 500
db_multi_az                = true
db_backup_retention_period = 14
db_deletion_protection     = true
db_skip_final_snapshot     = false
