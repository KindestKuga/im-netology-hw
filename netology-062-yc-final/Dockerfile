FROM python:3.12-slim AS base
RUN python -m pip install --no-cache-dir pip==26.3

FROM base AS builder
RUN python -m venv --without-pip /opt/venv
COPY app/requirements.txt /tmp/requirements.txt
RUN python -m pip --python /opt/venv install --no-cache-dir -r /tmp/requirements.txt

FROM base AS runner

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH"

COPY --from=builder /opt/venv /opt/venv
RUN groupadd -g 10001 appgroup && \
    useradd -u 10001 -g appgroup -s /usr/sbin/nologin -d /app appuser

WORKDIR /app
COPY --chmod=0644 app/main.py /app/main.py
COPY --chmod=0644 source/LICENSE /app/LICENSE

USER 10001:10001
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "5000", "--no-proxy-headers"]
