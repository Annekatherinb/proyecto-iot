#!/bin/bash
# Amazon Linux 2023 - Instalar y arrancar la API FastAPI
sudo dnf update -y
sudo dnf install -y python3 python3-pip git

# Instalar dependencias de la API
pip3 install fastapi uvicorn psycopg2-binary pika boto3 python-dotenv

# Crear directorio de la aplicación
mkdir -p /home/ec2-user/api
cd /home/ec2-user/api

# Copiar el código de la API (en producción usarías git clone)
# Por ahora el código se despliega manualmente via SSH
# Ver carpeta api/ del proyecto

# Crear servicio systemd para que la API arranque automáticamente
cat << 'EOF' | sudo tee /etc/systemd/system/fastapi.service
[Unit]
Description=FastAPI IoT Service
After=network.target

[Service]
User=ec2-user
WorkingDirectory=/home/ec2-user/api
ExecStart=/usr/local/bin/uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable fastapi
# Nota: el servicio arranca cuando copies el código (main.py) a /home/ec2-user/api/
