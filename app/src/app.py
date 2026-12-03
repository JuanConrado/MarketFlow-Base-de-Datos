"""
Placeholder de la API para que el rol 4 (Docker) pueda probar el contenedor
de principio a fin mientras el rol 5 construye los endpoints CRUD reales.

El rol 5 debe reemplazar/ampliar este archivo, pero manteniendo:
  - la forma de leer la configuración de la BD desde variables de entorno
  - el host "db" (nombre del servicio en docker-compose, no "localhost")
"""

import os
from flask import Flask, jsonify
import pymysql

app = Flask(__name__)

DB_CONFIG = {
    "host": os.getenv("DB_HOST", "db"),
    "port": int(os.getenv("DB_PORT", 3306)),
    "user": os.getenv("DB_USER", "proyecto_user"),
    "password": os.getenv("DB_PASSWORD", "proyecto_pass"),
    "database": os.getenv("DB_NAME", "minimarket"),
}


def get_connection():
    return pymysql.connect(**DB_CONFIG, cursorclass=pymysql.cursors.DictCursor)


@app.route("/")
def home():
    return jsonify({"status": "ok", "mensaje": "API del proyecto corriendo"})


@app.route("/health/db")
def health_db():
    """Endpoint de prueba: confirma que la API puede llegar a la base de datos."""
    try:
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute("SELECT 1 AS ok")
            result = cur.fetchone()
        conn.close()
        return jsonify({"db": "conectada", "resultado": result})
    except Exception as e:
        return jsonify({"db": "error", "detalle": str(e)}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000, debug=True)
