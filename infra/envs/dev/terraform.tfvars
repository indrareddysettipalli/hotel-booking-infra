aws_region  = "ap-south-1"
project     = "hotel-booking"
environment = "dev"

vpc_cidr             = "10.10.0.0/16"
availability_zones   = ["ap-south-1a", "ap-south-1b"]
public_subnet_cidrs  = ["10.10.1.0/24", "10.10.2.0/24"]
private_subnet_cidrs = ["10.10.11.0/24", "10.10.12.0/24"]

container_image         = "public.ecr.aws/nginx/nginx:stable"
container_port          = 80
task_cpu                = 256
task_memory             = 512
desired_count           = 1
log_retention_days      = 7
alb_deletion_protection = false

db_name                    = "hotel_db"
db_username                = "hotel_admin"
db_instance_class          = "db.t4g.micro"
db_allocated_storage       = 20
db_max_allocated_storage   = 50
db_multi_az                = false
db_backup_retention_period = 3
db_deletion_protection     = false
db_skip_final_snapshot     = true
