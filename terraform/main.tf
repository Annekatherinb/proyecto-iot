# =============================================
# 1. PostgreSQL EC2
# =============================================
resource "aws_instance" "postgres" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.postgres_sg.id]
  iam_instance_profile   = data.aws_iam_instance_profile.lab_profile.name
  user_data              = file("${path.module}/install_postgres.sh")

  tags = {
    Name = "Postgres-Server"
    Role = "Database"
  }
}

# =============================================
# 2. RabbitMQ EC2
# =============================================
resource "aws_instance" "rabbitmq" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.rabbitmq_sg.id]
  iam_instance_profile   = data.aws_iam_instance_profile.lab_profile.name
  user_data              = file("${path.module}/install_rabbitmq.sh")

  tags = {
    Name = "RabbitMQ-Server"
    Role = "MessageBroker"
  }
}

# =============================================
# 3. API REST x2 (detrás del Load Balancer)
#    Usa count = 2, igual que el ejemplo ALB del profesor
# =============================================
resource "aws_instance" "api" {
  count                  = 2
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnets[count.index]
  vpc_security_group_ids = [aws_security_group.api_sg.id]
  iam_instance_profile   = data.aws_iam_instance_profile.lab_profile.name
  user_data              = file("${path.module}/install_api.sh")

  tags = {
    Name = "API-Server-${count.index + 1}"
    Role = "BackendAPI"
  }
}

# =============================================
# 4. Worker / Consumer EC2
# =============================================
resource "aws_instance" "worker" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.worker_sg.id]
  iam_instance_profile   = data.aws_iam_instance_profile.lab_profile.name
  user_data              = file("${path.module}/install_worker.sh")

  tags = {
    Name = "Worker-Server"
    Role = "AsyncWorker"
  }
}

# =============================================
# 5. Producer EC2
# =============================================
resource "aws_instance" "producer" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.producer_sg.id]
  iam_instance_profile   = data.aws_iam_instance_profile.lab_profile.name
  user_data              = file("${path.module}/install_producer.sh")

  tags = {
    Name = "Producer-Server"
    Role = "EventProducer"
  }
}

# =============================================
# 6. Target Group para el ALB
#    Las 2 APIs se registran aquí
# =============================================
resource "aws_lb_target_group" "api_tg" {
  name     = "iot-api-tg"
  port     = 8000
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/health"
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_target_group_attachment" "api_tg_attachment" {
  count            = 2
  target_group_arn = aws_lb_target_group.api_tg.arn
  target_id        = aws_instance.api[count.index].id
  port             = 8000
}

# =============================================
# 7. Application Load Balancer (ALB)
# =============================================
resource "aws_lb" "api_alb" {
  name               = "iot-api-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = var.subnets

  tags = {
    Name = "IoT-API-ALB"
  }
}

resource "aws_lb_listener" "alb_listener" {
  load_balancer_arn = aws_lb.api_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api_tg.arn
  }
}

# =============================================
# 8. Parameter Store — guarda las IPs dinámicas
#    Igual que el ejemplo del profesor
# =============================================
resource "aws_ssm_parameter" "rabbitmq_ip" {
  name        = "/iot-project/dev/rabbitmq/public_ip"
  type        = "String"
  value       = aws_instance.rabbitmq.public_ip
  description = "IP pública del servidor RabbitMQ"
}

resource "aws_ssm_parameter" "postgres_ip" {
  name        = "/iot-project/dev/postgres/public_ip"
  type        = "String"
  value       = aws_instance.postgres.public_ip
  description = "IP pública del servidor PostgreSQL"
}

resource "aws_ssm_parameter" "worker_ip" {
  name        = "/iot-project/dev/worker/public_ip"
  type        = "String"
  value       = aws_instance.worker.public_ip
  description = "IP pública del servidor Worker"
}

resource "aws_ssm_parameter" "alb_dns" {
  name        = "/iot-project/dev/alb/dns_name"
  type        = "String"
  value       = aws_lb.api_alb.dns_name
  description = "DNS del Load Balancer (punto de entrada a las APIs)"
}
# Referencia al LabRole que ya existe en AWS Academy (no se crea, solo se usa)
data "aws_iam_instance_profile" "lab_profile" {
  name = "LabInstanceProfile"
}
