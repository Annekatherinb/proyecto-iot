import json
import time
import pika
import psycopg2
import sys
sys.path.append('/home/ec2-user/api')  # para reutilizar get_parameter.py

from get_parameter import get_ssm_parameter

# ── Conexión a PostgreSQL ────────────────────────────────────────────────────

def get_db_connection():
    postgres_ip = get_ssm_parameter(
        name="/iot-project/dev/postgres/public_ip",
        default="localhost"
    )
    return psycopg2.connect(
        host=postgres_ip,
        port=5432,
        database="iotdb",
        user="admin",
        password="password123"
    )

def update_task_status(task_id: str, status: str):
    """Actualiza el estado de la tarea en la DB."""
    conn = get_db_connection()
    cur = conn.cursor()
    cur.execute(
        "UPDATE tasks SET status = %s, updated_at = NOW() WHERE task_id = %s",
        (status, task_id)
    )
    conn.commit()
    cur.close()
    conn.close()

# ── Procesamiento del mensaje ────────────────────────────────────────────────

def process_task(task_id: str, payload: str):
    """
    Aquí va la lógica real del trabajo asíncrono.
    Por ahora simula trabajo con un sleep.
    """
    print(f"[WORKER] Procesando tarea {task_id}...")
    print(f"[WORKER] Payload: {payload}")

    # Simula que el trabajo tarda 2 segundos
    time.sleep(2)

    # Aquí puedes agregar lógica real:
    # - Llamar a un sensor IoT
    # - Transformar datos
    # - Guardar resultados en otra tabla
    print(f"[WORKER] Tarea {task_id} completada.")

# ── Callback de RabbitMQ ─────────────────────────────────────────────────────

def on_message(channel, method, properties, body):
    """
    Se ejecuta cada vez que llega un mensaje de la cola 'tasks'.
    """
    try:
        data = json.loads(body)
        task_id = data["task_id"]
        payload = data["payload"]

        # 1. Marcar como 'processing'
        update_task_status(task_id, "processing")

        # 2. Procesar el trabajo
        process_task(task_id, payload)

        # 3. Marcar como 'completed'
        update_task_status(task_id, "completed")

        # 4. Confirmar a RabbitMQ que el mensaje fue procesado
        channel.basic_ack(delivery_tag=method.delivery_tag)

    except Exception as e:
        print(f"[WORKER] Error procesando tarea: {e}")
        # Marcar como 'failed' y rechazar el mensaje
        try:
            update_task_status(data.get("task_id", "unknown"), "failed")
        except:
            pass
        channel.basic_nack(delivery_tag=method.delivery_tag, requeue=False)

# ── Loop principal ───────────────────────────────────────────────────────────

def main():
    rabbitmq_ip = get_ssm_parameter(
        name="/iot-project/dev/rabbitmq/public_ip",
        default="localhost"
    )

    print(f"[WORKER] Conectando a RabbitMQ en {rabbitmq_ip}...")

    credentials = pika.PlainCredentials("admin", "password123")
    params = pika.ConnectionParameters(
        host=rabbitmq_ip,
        credentials=credentials,
        heartbeat=600,
        blocked_connection_timeout=300
    )

    connection = pika.BlockingConnection(params)
    channel = connection.channel()

    # Declarar la cola (idempotente — no importa si ya existe)
    channel.queue_declare(queue="tasks", durable=True)

    # Procesar de a 1 mensaje a la vez (no tomar más hasta terminar el actual)
    channel.basic_qos(prefetch_count=1)
    channel.basic_consume(queue="tasks", on_message_callback=on_message)

    print("[WORKER] Esperando mensajes. Ctrl+C para salir.")
    channel.start_consuming()

if __name__ == "__main__":
    main()
