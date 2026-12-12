import json
import sys
from datetime import datetime

from main import connect

response = json.loads(sys.argv[1])
request_id = response["id"] if isinstance(response, dict) else response
if type(request_id) is not int or request_id < 1:
    raise SystemExit("Expected a request ID or the JSON response from GET /")

with connect() as db, db.cursor() as cursor:
    cursor.execute(
        "SELECT id, request_date, request_ip FROM requests WHERE id = %s",
        (request_id,),
    )
    row = cursor.fetchone()
    if row is None:
        raise SystemExit("HTTP row not found in MySQL")
    _, request_time, request_ip = row
    if isinstance(response, dict):
        expected_time = datetime.fromisoformat(response["time"]).replace(tzinfo=None)
        if request_time != expected_time or request_ip != response["ip"]:
            raise SystemExit("HTTP response does not match its MySQL row")
    if "--tls" in sys.argv[2:]:
        cursor.execute("SHOW SESSION STATUS LIKE 'Ssl_cipher'")
        cipher = cursor.fetchone()
        if not cipher or not cipher[1]:
            raise SystemExit("MySQL session is not protected by TLS")
        print(f"MySQL TLS cipher: {cipher[1]}")

print(f"PASS: stored request {request_id} {request_time.isoformat()} {request_ip}")
