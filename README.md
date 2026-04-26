# Proyecto IoT — AWS con Terraform + Docker

## Estructura del proyecto
```
proyecto-iot/
├── Dockerfile              ← entorno de desarrollo (igual al del profesor + OpenTofu)
├── requirements.txt        ← dependencias Python
├── terraform/              ← infraestructura AWS
│   ├── providers.tf
│   ├── variables.tf        ← ⚠️ EDITA ESTO con tu VPC, subnets y key pair
│   ├── main.tf
│   ├── security_groups.tf
│   ├── outputs.tf
│   ├── install_postgres.sh
│   ├── install_rabbitmq.sh
│   ├── install_api.sh
│   ├── install_worker.sh
│   └── install_producer.sh
├── api/                    ← FastAPI (se despliega en 2 EC2)
│   ├── main.py
│   ├── database.py
│   ├── get_parameter.py
│   └── requirements.txt
├── worker/                 ← Consumer RabbitMQ (1 EC2)
│   ├── worker.py
│   └── get_parameter.py
└── producer/               ← Productor de eventos (1 EC2)
    └── producer.py
```

---

## PASO 1 — Construir el contenedor Docker

```bash
sudo docker build -t iot_project_image .
```

---

## PASO 2 — Arrancar el contenedor con tu carpeta montada

```bash
sudo docker run -it \
  --name iot_project \
  -v $(pwd):/app \
  iot_project_image bash
```

---

## PASO 3 — Configurar credenciales AWS Academy (dentro del contenedor)

```bash
# En AWS Academy → "AWS Details" → "Show" → copia las credenciales
cat > ~/.aws/credentials << 'EOF'
[default]
aws_access_key_id = ASIA...
aws_secret_access_key = ...
aws_session_token = ...
EOF

aws s3 ls   # verificar que funciona
```

> Las credenciales expiran cada ~4 horas. Repite este paso cada sesión.

---

## PASO 4 — Editar variables.tf con tus valores de AWS

Abre terraform/variables.tf y cambia vpc_id, subnets, subnet_id y key_name.
Los encuentras en: AWS Console → VPC → Your VPCs / Subnets y EC2 → Key Pairs.

---

## PASO 5 — Desplegar con OpenTofu (dentro del contenedor)

```bash
cd /app/terraform
tofu init
tofu plan
tofu apply    # escribe 'yes'
```

Al terminar verás las IPs y el DNS del ALB en los outputs.

---

## PASO 6 — Copiar el código a las EC2 (desde tu terminal local)

```bash
# API (repite para las 2 IPs)
scp -i tu-key.pem -r api/* ec2-user@<IP_API_1>:/home/ec2-user/api/
scp -i tu-key.pem -r api/* ec2-user@<IP_API_2>:/home/ec2-user/api/
ssh -i tu-key.pem ec2-user@<IP_API_1> "sudo systemctl start fastapi"
ssh -i tu-key.pem ec2-user@<IP_API_2> "sudo systemctl start fastapi"

# Worker
scp -i tu-key.pem -r worker/* ec2-user@<IP_WORKER>:/home/ec2-user/worker/
ssh -i tu-key.pem ec2-user@<IP_WORKER> "sudo systemctl start worker"

# Producer
scp -i tu-key.pem -r producer/* ec2-user@<IP_PRODUCER>:/home/ec2-user/producer/
ssh -i tu-key.pem ec2-user@<IP_PRODUCER> "sudo systemctl start producer"
```

---

## PASO 7 — Verificar

```bash
curl http://<ALB_DNS>/health
curl -X POST http://<ALB_DNS>/tasks -H "Content-Type: application/json" -d '{"payload":"temperatura=25.5"}'
curl http://<ALB_DNS>/tasks/<task_id>
# Swagger: http://<ALB_DNS>/docs
# RabbitMQ UI: http://<IP_RABBITMQ>:15672  (admin/password123)
```

---

## PASO 8 — Destruir todo al terminar

```bash
cd /app/terraform && tofu destroy
```

> Siempre destruye los recursos. AWS Academy tiene creditos limitados.
