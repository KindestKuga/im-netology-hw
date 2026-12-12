import os
from datetime import datetime, timezone
from ipaddress import ip_address
from pathlib import Path

import mysql.connector
from fastapi import FastAPI, HTTPException, Request

app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
DB_ERRORS = (mysql.connector.Error, OSError, ValueError, KeyError)


def connect():
    password = Path(os.environ["DB_PASSWORD_FILE"]).read_text().rstrip("\r\n")
    if not password:
        raise OSError("DB password file is empty")

    # Cloud sets a CA and verifies both the chain and the DB hostname.
    ca = os.getenv("DB_SSL_CA")
    tls = {"ssl_ca": ca, "ssl_verify_cert": True, "ssl_verify_identity": True} if ca else {}
    return mysql.connector.connect(
        host=os.environ["DB_HOST"],
        user=os.environ["DB_USER"],
        password=password,
        database=os.environ["DB_NAME"],
        connection_timeout=3,
        read_timeout=3,
        write_timeout=3,
        **tls,
    )


@app.get("/healthz")
def health():
    return {"status": "alive"}


@app.get("/readyz")
def ready():
    try:
        with connect() as db, db.cursor() as cursor:
            cursor.execute("SELECT id FROM requests LIMIT 1")
            cursor.fetchall()
    except DB_ERRORS:
        raise HTTPException(503, "Database unavailable") from None
    return {"status": "ready"}


@app.get("/")
def index(request: Request):
    # Only Nginx exposes a port; it overwrites this header.
    try:
        client = str(ip_address(request.headers.get("x-real-ip", "")))
    except ValueError:
        raise HTTPException(400, "Expected a request through the ingress") from None

    now = datetime.now(timezone.utc)
    try:
        with connect() as db, db.cursor() as cursor:
            cursor.execute(
                "INSERT INTO requests (request_date, request_ip) VALUES (%s, %s)",
                (now.replace(tzinfo=None), client),
            )
            row_id = cursor.lastrowid
            db.commit()
    except DB_ERRORS:
        raise HTTPException(503, "Database unavailable") from None
    return {"id": row_id, "time": now.isoformat(), "ip": client}
