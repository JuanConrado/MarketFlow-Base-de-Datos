# Proyecto Final - Bases de Datos

Proyecto de la materia de Bases de Datos: una base de datos en MySQL con su lógica
(funciones, procedimientos, vistas y triggers), expuesta a través de una API en
Python, todo corriendo en contenedores con Docker.

## Estructura del repositorio

```
.
├── docker-compose.yml
├── .env.example
├── README.md
├── app/
│   ├── Dockerfile
│   ├── requirements.txt
│   └── src/
│       └── app.py
├── sql/
│   ├── 01_schema.sql
│   ├── 02_functions.sql
│   ├── 03_procedures.sql
│   ├── 04_views.sql
│   ├── 05_triggers.sql
│   └── 06_seed.sql
└── docs/
    └── diagrama_er.png
```

## Qué necesitas para correrlo

Solo Docker Desktop (o Docker + Docker Compose si estás en Linux). No hay que
instalar Python, MySQL ni nada más en tu máquina, todo corre adentro de los
contenedores.

## Cómo levantarlo

```bash
cp .env.example .env
docker compose up --build
```

Con eso Docker arma la red interna, levanta MySQL, le carga automáticamente
los scripts de `sql/` (en orden, por eso están numerados del 01 al 06), espera
a que la base de datos esté lista de verdad, y después levanta la API conectada
a ella.

## Cómo saber que funcionó

- http://localhost:8000/ te debería devolver un mensaje de que la API está corriendo.
- http://localhost:8000/health/db te dice si la API logró conectarse a la base de datos.
- Si quieres entrar directo a la base de datos con un cliente MySQL:

```bash
mysql -h 127.0.0.1 -P 3307 -u proyecto_user -p minimarket
```

## Ver la base de datos de forma visual (Adminer)

Para la demo o si alguien quiere ver las tablas sin usar la terminal, el
proyecto trae **Adminer**, un panel de administración de bases de datos que
corre en el navegador:

1. Entra a http://localhost:8080
2. Llena el formulario de login así:
   - Sistema: **MySQL**
   - Servidor: `db`
   - Usuario: `proyecto_user` (el de tu `.env`)
   - Contraseña: la de `DB_PASSWORD` en tu `.env`
   - Base de datos: `minimarket`
3. Ya puedes ver las tablas, navegar los datos y correr consultas SQL desde
   la pestaña "Comando SQL", todo sin tocar la terminal.

No hay que instalar nada aparte: Adminer ya viene como otro servicio dentro
del `docker-compose.yml` y se levanta junto con todo lo demás.

## Para apagarlo

```bash
docker compose down      # apaga, pero deja los datos guardados
docker compose down -v   # apaga y borra también los datos
```

## Ojo con esto: actualizar los scripts SQL

MySQL solo corre los archivos de `sql/` la primera vez que arranca con la base
vacía. Si alguien edita su script después de que ya corrimos el proyecto una
vez, ese cambio no se aplica solo con `docker compose up`. Hay que bajar todo
con `docker compose down -v` y volver a subirlo para que se vuelva a ejecutar
desde cero. Si algo "no está pegando" después de un cambio en el SQL, probablemente
sea por esto.

## Para el que arme la API (rol 5)

La conexión a la base de datos ya está resuelta por variables de entorno, no
hay que tocarlas: `DB_HOST=db`, `DB_PORT=3306`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`.
En `app/src/app.py` dejé un endpoint de ejemplo (`/health/db`) que muestra cómo
conectarse con pymysql, de ahí se puede partir para los endpoints reales. Si
deciden usar FastAPI en vez de Flask, hay una nota de qué cambiar en el
Dockerfile. Cada vez que agreguen una librería nueva a `requirements.txt` hay
que reconstruir con `--build` para que quede instalada.

## Para los que suben los scripts SQL (roles 1, 2 y 3)

Guarden su script en el archivo que le corresponde dentro de `sql/`, respetando
el nombre (`01_schema.sql`, `02_functions.sql`, etc.) para que se ejecuten en
el orden correcto. Si una función, procedimiento o trigger tiene más de una
instrucción adentro, hay que usar `DELIMITER $$ ... END $$ DELIMITER ;`, si no
MySQL no sabe dónde termina la definición.

## Recordatorio de entregas

Además del repo, falta el documento (máx. 5 páginas) con el problema, el
modelo ER, el diccionario de datos y la justificación de cada función,
procedimiento, vista y trigger, más la sustentación en vivo. A mí me toca
explicar la parte de arquitectura y contenedores.

## Si cambiamos de motor

Este compose está armado para MySQL. Si en algún momento el equipo decide
pasarse a PostgreSQL, avisen y lo ajusto (cambia la imagen, las variables de
entorno, el puerto y el driver que usa la API).
