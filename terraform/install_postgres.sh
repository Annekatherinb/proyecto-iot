#!/bin/bash
# Amazon Linux 2023 - Instalar PostgreSQL 15
sudo dnf update -y
sudo dnf install -y postgresql15-server

# Inicializar la base de datos
sudo postgresql-setup --initdb

# Aceptar conexiones externas
sudo sed -i "s/#listen_addresses = 'localhost'/listen_addresses = '*'/g" /var/lib/pgsql/data/postgresql.conf

# Permitir conexiones desde cualquier IP
echo "host    all             all             0.0.0.0/0               scram-sha-256" | sudo tee -a /var/lib/pgsql/data/pg_hba.conf

# Habilitar e iniciar Postgres
sudo systemctl enable postgresql
sudo systemctl start postgresql

# Crear base de datos, usuario y tabla Tasks
sudo -u postgres psql -c "CREATE USER admin WITH PASSWORD 'password123';"
sudo -u postgres psql -c "CREATE DATABASE iotdb OWNER admin;"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE iotdb TO admin;"

# Crear la tabla Tasks que usa la API
sudo -u postgres psql -d iotdb -c "
CREATE TABLE IF NOT EXISTS tasks (
    task_id     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    status      VARCHAR(20) NOT NULL DEFAULT 'pending',
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMP NOT NULL DEFAULT NOW(),
    payload     TEXT
);
"

sudo -u postgres psql -d iotdb -c "GRANT ALL PRIVILEGES ON TABLE tasks TO admin;"
