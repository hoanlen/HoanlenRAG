FROM python:3.11-slim

LABEL maintainer="Hoanlen"
LABEL description="LightRAG production server with dual LLM mode support"

RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY docker/requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY docker/entrypoint.sh .
RUN chmod +x entrypoint.sh

EXPOSE 9621

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -f http://localhost:9621/auth-status || exit 1

ENTRYPOINT ["/app/entrypoint.sh"]
