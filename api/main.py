import uuid
import json
import pika
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from database import get_connection
from get_parameter import get_ssm_parameter

app = FastAPI(
    title="IoT Task API",
    description="API REST asíncrona con RabbitMQ y PostgreSQL",
    version="1.0.0"
)

# ── Modelos ──────────────────────────────────────────────────────────────────

class TaskRequest(BaseModel):
    payload: str  # datos del evento IoT (puede ser JSON como string)

# ── Helpers ──────────────────────────────────────────────────────────────────

def publish_to_rabbitmq(task_id: str, payload: str):
    """Publica el trabajo en la cola de RabbitMQ."""
    rabbitmq_ip = get_ssm_parameter(
        name="/iot-project/dev/rabbitmq/public_ip",
        default="localhost"
    )
    credentials = pika.PlainCredentials("admin", "password123")
    params = pika.ConnectionParameters(host=rabbitmq_ip, credentials=credentials)
    connection = pika.BlockingConnection(params)
    channel = connection.channel()
    channel.queue_declare(queue="tasks", durable=True)

    message = json.dumps({"task_id": task_id, "payload": payload})
    channel.basic_publish(
        exchange="",
        routing_key="tasks",
        body=message,
        properties=pika.BasicProperties(delivery_mode=2)  # mensaje persistente
    )
    connection.close()

# ── Endpoints ────────────────────────────────────────────────────────────────

@app.get("/health")
def health():
    """Health check — el ALB lo usa para saber si esta instancia está viva."""
    return {"status": "ok"}


@app.post("/tasks", status_code=202)
def create_task(request: TaskRequest):
    """
    POST /tasks — Recibe un evento, lo guarda en DB con status 'pending'
    y lo manda a RabbitMQ. Responde 202 con el TaskId.
    """
    task_id = str(uuid.uuid4())

    # 1. Guardar en la DB con status 'pending'
    conn = get_connection()
    cur = conn.cursor()
    cur.execute(
        "INSERT INTO tasks (task_id, status, payload) VALUES (%s, %s, %s)",
        (task_id, "pending", request.payload)
    )
    conn.commit()
    cur.close()
    conn.close()

    # 2. Publicar en RabbitMQ para que el worker lo procese
    publish_to_rabbitmq(task_id, request.payload)

    return {"task_id": task_id, "status": "pending"}


@app.get("/tasks/{task_id}")
def get_task(task_id: str):
    """
    GET /tasks/{task_id} — Consulta el estado de una tarea.
    El actor usa este endpoint para saber si su tarea ya fue procesada.
    """
    conn = get_connection()
    cur = conn.cursor()
    cur.execute(
        "SELECT task_id, status, created_at, updated_at FROM tasks WHERE task_id = %s",
        (task_id,)
    )
    row = cur.fetchone()
    cur.close()
    conn.close()

    if not row:
        raise HTTPException(status_code=404, detail="Tarea no encontrada")

    return {
        "task_id": str(row[0]),
        "status": row[1],
        "created_at": str(row[2]),
        "updated_at": str(row[3])
    }


@app.get("/tasks")
def list_tasks():
    """GET /tasks — Lista todas las tareas (para monitoreo)."""
    conn = get_connection()
    cur = conn.cursor()
    cur.execute("SELECT task_id, status, created_at FROM tasks ORDER BY created_at DESC LIMIT 50")
    rows = cur.fetchall()
    cur.close()
    conn.close()

    return [
        {"task_id": str(r[0]), "status": r[1], "created_at": str(r[2])}
        for r in rows
    ]


@app.delete("/tasks/{task_id}", status_code=202)
def delete_task(task_id: str):
    """
    DELETE /tasks/{task_id} — Marca la tarea como 'cancelled'.
    Es asíncrono (202) porque el worker puede estar procesándola.
    """
    conn = get_connection()
    cur = conn.cursor()
    cur.execute(
        "UPDATE tasks SET status = 'cancelled', updated_at = NOW() WHERE task_id = %s",
        (task_id,)
    )
    if cur.rowcount == 0:
        cur.close()
        conn.close()
        raise HTTPException(status_code=404, detail="Tarea no encontrada")
    conn.commit()
    cur.close()
    conn.close()

    return {"task_id": task_id, "status": "cancelled"}
