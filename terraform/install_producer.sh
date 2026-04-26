#!/bin/bash
# Amazon Linux 2023 - Instalar dependencias del Producer
sudo dnf update -y
sudo dnf install -y python3 python3-pip git

pip3 install requests boto3

mkdir -p /home/ec2-user/producer

# Servicio systemd para el producer (corre en loop enviando eventos)
cat << 'EOF' | sudo tee /etc/systemd/system/producer.service
[Unit]
Description=IoT Event Producer
After=network.target

[Service]
User=ec2-user
WorkingDirectory=/home/ec2-user/producer
ExecStart=/usr/bin/python3 producer.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable producer
