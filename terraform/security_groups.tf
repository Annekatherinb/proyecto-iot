# =============================================
# Security Group: ALB (Load Balancer)
# Recibe tráfico HTTP del mundo exterior
# =============================================
resource "aws_security_group" "alb_sg" {
  name        = "iot_alb_sg"
  description = "Permitir trafico HTTP al ALB"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "iot_alb_sg" }
}

# =============================================
# Security Group: API REST
# Solo recibe tráfico del ALB (no del mundo)
# =============================================
resource "aws_security_group" "api_sg" {
  name        = "iot_api_sg"
  description = "Permitir HTTP desde el ALB y SSH"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP solo desde el Load Balancer"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "iot_api_sg" }
}

# =============================================
# Security Group: RabbitMQ
# =============================================
resource "aws_security_group" "rabbitmq_sg" {
  name        = "iot_rabbitmq_sg"
  description = "Allow SSH, AMQP, and RabbitMQ Management"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Puerto AMQP — por donde publican y consumen mensajes
  ingress {
    from_port   = 5672
    to_port     = 5672
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Puerto UI de administración web de RabbitMQ
  ingress {
    from_port   = 15672
    to_port     = 15672
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "iot_rabbitmq_sg" }
}

# =============================================
# Security Group: Async Worker
# Solo SSH — él llama hacia afuera, no recibe
# =============================================
resource "aws_security_group" "worker_sg" {
  name        = "iot_worker_sg"
  description = "Allow SSH only - Worker inicia conexiones salientes"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "iot_worker_sg" }
}

# =============================================
# Security Group: PostgreSQL
# =============================================
resource "aws_security_group" "postgres_sg" {
  name        = "iot_postgres_sg"
  description = "Allow SSH and PostgreSQL"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "iot_postgres_sg" }
}

# =============================================
# Security Group: Producer
# Solo SSH — él hace POST a la API
# =============================================
resource "aws_security_group" "producer_sg" {
  name        = "iot_producer_sg"
  description = "Allow SSH only - Producer hace POST hacia el ALB"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "iot_producer_sg" }
}
