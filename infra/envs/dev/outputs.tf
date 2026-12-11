output "alb_dns_name" {
  value = module.ecs.alb_dns_name
}

output "ecs_cluster_name" {
  value = module.ecs.cluster_name
}

output "rds_address" {
  value = module.rds.db_address
}

output "vpc_id" {
  value = module.network.vpc_id
}
