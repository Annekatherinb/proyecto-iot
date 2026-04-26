#!/bin/bash
# Amazon Linux 2023 - Instalar dependencias del Worker
sudo dnf update -y
sudo dnf install -y python3 python3-pip git

pip3 install pika psycopg2-binary boto3 requests

mkdir -p /home/ec2-user/worker

# Servicio systemd para el worker
cat << 'EOF' | sudo tee /etc/systemd/system/worker.service
[Unit]
Description=IoT Async Worker
After=network.target

[Service]
User=ec2-user
WorkingDirectory=/home/ec2-user/worker
ExecStart=/usr/bin/python3 worker.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable worker
# Nota: el servicio arranca cuando copies worker.py a /home/ec2-user/worker/
