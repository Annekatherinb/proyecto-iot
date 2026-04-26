#!/bin/bash
# Amazon Linux 2023 - Instalar RabbitMQ via Docker (igual que el ejemplo del profesor)
sudo dnf update -y
sudo dnf install -y docker

sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

sudo systemctl enable docker
sudo systemctl start docker
sudo usermod -aG docker ec2-user

mkdir -p /home/ec2-user/rabbitmq
cd /home/ec2-user/rabbitmq

cat << 'EOF' > docker-compose.yml
services:
  rabbitmq:
    image: rabbitmq:3-management
    container_name: rabbitmq_server
    ports:
      - "5672:5672"
      - "15672:15672"
    environment:
      RABBITMQ_DEFAULT_USER: admin
      RABBITMQ_DEFAULT_PASS: password123
    healthcheck:
      test: ["CMD", "rabbitmq-diagnostics", "-q", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5
EOF

chown -R ec2-user:ec2-user /home/ec2-user/rabbitmq
sudo docker-compose up -d
