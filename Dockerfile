FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir uv==0.8.15

COPY pyproject.toml uv.lock README.md ./
COPY unraid_mcp/ ./unraid_mcp/

# Install the exact versions pinned in uv.lock. A plain `uv pip install .`
# ignores the lock and pulls the newest deps, which broke the 2026-10-20 build.
RUN uv export --frozen --no-dev --no-hashes --no-emit-project -o /tmp/requirements.txt \
    && uv pip install --system --no-cache -r /tmp/requirements.txt \
    && uv pip install --system --no-cache --no-deps . \
    && rm /tmp/requirements.txt

RUN useradd --create-home appuser
USER appuser

EXPOSE 6970

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD curl -sf -X POST http://localhost:6970/mcp -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' -d '{"jsonrpc":"2.0","id":1,"method":"ping"}' | grep -q '"result"' || exit 1

CMD ["unraid-mcp-server"]
