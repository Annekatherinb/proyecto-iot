import time
import json
import random
import requests
import boto3
from botocore.exceptions import ClientError

# ── Leer el DNS del ALB desde Parameter Store (igual que hace el profesor) ──

def get_ssm_parameter(name: str, default: str = None) -> str:
    client = boto3.client("ssm", region_name="us-east-1")
    try:
        response = client.get_parameter(Name=name)
        return response["Parameter"]["Value"]
    except ClientError as e:
        if e.response["Error"]["Code"] == "ParameterNotFound":
            print(f"[WARN] Parámetro '{name}' no encontrado. Usando: '{default}'")
            return default
        raise

# ── Generador de eventos IoT sintéticos ─────────────────────────────────────

def generate_event():
    """
    Simula un evento de sensor IoT.
    En un proyecto real esto vendría de un dispositivo físico.
    """
    sensors = ["temperatura", "humedad", "presion", "luminosidad"]
    return {
        "sensor": random.choice(sensors),
        "value": round(random.uniform(0, 100), 2),
        "unit": "unit",
        "timestamp": time.time()
    }

# ── Envío del evento a la API ────────────────────────────────────────────────

def send_event(api_base_url: str):
    event = generate_event()
    payload = json.dumps(event)

    try:
        response = requests.post(
            f"{api_base_url}/tasks",
            json={"payload": payload},
            timeout=5
        )
        if response.status_code == 202:
            data = response.json()
            print(f"[PRODUCER] Evento enviado → task_id: {data['task_id']} | sensor: {event['sensor']} = {event['value']}")
        else:
            print(f"[PRODUCER] Respuesta inesperada: {response.status_code} — {response.text}")

    except requests.exceptions.RequestException as e:
        print(f"[PRODUCER] Error enviando evento: {e}")

# ── Loop principal ───────────────────────────────────────────────────────────

def main():
    alb_dns = get_ssm_parameter(
        name="/iot-project/dev/alb/dns_name",
        default="localhost"
    )
    api_base_url = f"http://{alb_dns}"

    print(f"[PRODUCER] Enviando eventos a: {api_base_url}")
    print("[PRODUCER] Ctrl+C para detener.\n")

    while True:
        send_event(api_base_url)
        # Espera entre 3 y 8 segundos entre eventos (simula sensores reales)
        interval = random.randint(3, 8)
        time.sleep(interval)

if __name__ == "__main__":
    main()
