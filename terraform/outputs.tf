output "alb_dns_name" {
  value       = aws_lb.api_alb.dns_name
  description = "URL del Load Balancer — usa esta para llamar a la API"
}

output "rabbitmq_public_ip" {
  value       = aws_instance.rabbitmq.public_ip
  description = "IP del servidor RabbitMQ (UI en puerto 15672)"
}

output "postgres_public_ip" {
  value       = aws_instance.postgres.public_ip
  description = "IP del servidor PostgreSQL"
}

output "worker_public_ip" {
  value       = aws_instance.worker.public_ip
  description = "IP del servidor Worker"
}

output "producer_public_ip" {
  value       = aws_instance.producer.public_ip
  description = "IP del servidor Producer"
}

output "api_ips" {
  value       = aws_instance.api[*].public_ip
  description = "IPs de las 2 instancias de API"
}
