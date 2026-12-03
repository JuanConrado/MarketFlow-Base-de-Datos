FROM python:3.11-slim

WORKDIR /app

# Instala dependencias de Python primero (se cachea mientras no cambie requirements.txt)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copia el código de la API
COPY src/ ./src

EXPOSE 8000

# Placeholder: el rol 5 reemplaza/ajusta src/app.py con los endpoints reales.
# Si el equipo decide usar FastAPI en vez de Flask, cambiar este CMD por:
#   CMD ["uvicorn", "src.app:app", "--host", "0.0.0.0", "--port", "8000"]
# y agregar "fastapi" y "uvicorn" a requirements.txt en vez de "flask".
CMD ["python", "src/app.py"]
