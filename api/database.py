import psycopg2
from get_parameter import get_ssm_parameter

def get_connection():

    postgres_ip = get_ssm_parameter(
        name="/iot-project/dev/postgres/public_ip",
        default="localhost"
    )

    conn = psycopg2.connect(
        host=postgres_ip,
        port=5432,
        database="iotdb",
        user="admin",
        password="password123"
    )
    return conn
