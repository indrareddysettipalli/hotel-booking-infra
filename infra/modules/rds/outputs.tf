output "db_address" {
  description = "Hostname of the database"
  value       = aws_db_instance.main.address
}

output "db_port" {
  value = aws_db_instance.main.port
}

output "db_name" {
  value = aws_db_instance.main.db_name
}

output "db_secret_arn" {
  description = "Secrets Manager secret that holds the master username and password"
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}
