"""API de productos de Andes Market (FastAPI + PostgreSQL)."""
import logging
import os
import threading
import time
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.responses import JSONResponse
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool
from pydantic import BaseModel, Field

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("andes-api")

VERSION = os.getenv("APP_VERSION", "dev")

pool = ConnectionPool(
    kwargs={
        "host": os.getenv("DB_HOST", "localhost"),
        "port": os.getenv("DB_PORT", "5432"),
        "dbname": os.getenv("DB_NAME", "andes"),
        "user": os.getenv("DB_USER", "andes"),
        "password": os.getenv("DB_PASSWORD", ""),
        "row_factory": dict_row,
    },
    min_size=1,
    max_size=8,
    timeout=3,
    check=ConnectionPool.check_connection,  # descarta conexiones muertas si la BD reinicia
    open=False,
)
schema_ready = threading.Event()


def init_schema() -> None:
    while not schema_ready.is_set():
        try:
            with pool.connection() as conn:
                # Bloqueo para que dos replicas no creen la tabla a la vez
                conn.execute("SELECT pg_advisory_xact_lock(2026)")
                conn.execute(
                    "CREATE TABLE IF NOT EXISTS products ("
                    "id SERIAL PRIMARY KEY, name TEXT NOT NULL, "
                    "price NUMERIC(10,2) NOT NULL CHECK (price >= 0))"
                )
            schema_ready.set()
            log.info("base de datos lista")
        except Exception as exc:
            log.warning("base de datos no disponible: %s", exc)
            time.sleep(3)


@asynccontextmanager
async def lifespan(_: FastAPI):
    pool.open()
    threading.Thread(target=init_schema, daemon=True).start()
    yield
    pool.close()


app = FastAPI(title="Andes Market API", lifespan=lifespan)


class Product(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    price: float = Field(ge=0, lt=100_000_000)


@app.get("/healthz")
async def healthz():
    """Liveness: solo el proceso, sin depender de la BD."""
    return {"status": "ok"}


@app.get("/readyz")
def readyz():
    """Readiness: solo recibe trafico si puede consultar la BD."""
    try:
        if not schema_ready.is_set():
            raise RuntimeError("esquema pendiente")
        with pool.connection(timeout=2) as conn:
            conn.execute("SELECT 1")
        return {"status": "ready"}
    except Exception as exc:
        log.warning("readiness fallida: %s", exc)
        return JSONResponse({"status": "not ready"}, status_code=503)


@app.get("/api/products")
def list_products():
    with pool.connection() as conn:
        rows = conn.execute("SELECT id, name, price::float AS price FROM products ORDER BY id DESC LIMIT 50").fetchall()
    return {"version": VERSION, "items": rows}


@app.post("/api/products", status_code=201)
def create_product(product: Product):
    with pool.connection() as conn:
        row = conn.execute(
            "INSERT INTO products (name, price) VALUES (%s, %s) RETURNING id, name, price::float AS price",
            (product.name, product.price),
        ).fetchone()
    log.info("producto creado id=%s", row["id"])
    return row
