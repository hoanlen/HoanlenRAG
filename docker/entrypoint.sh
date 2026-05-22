#!/bin/bash
set -e

echo "======================================"
echo "  HoanlenRAG Cloud - LightRAG Server"
echo "  Deploy Mode: ${DEPLOY_MODE:-local}"
echo "======================================"

if [ "${DEPLOY_MODE}" = "cloud" ]; then
    echo "[MODE] Cloud API mode - using ${CLOUD_LLM_MODEL}"
    export LLM_BINDING="${CLOUD_LLM_BINDING:-openai}"
    export LLM_MODEL="${CLOUD_LLM_MODEL:-deepseek-chat}"
    export LLM_BINDING_HOST="${CLOUD_LLM_HOST:-https://api.deepseek.com/v1}"
    export EMBEDDING_BINDING="${CLOUD_LLM_BINDING:-openai}"
    export EMBEDDING_BINDING_HOST="${CLOUD_LLM_HOST:-https://api.deepseek.com/v1}"
else
    echo "[MODE] Local Ollama mode - using ${LLM_MODEL}"
    export LLM_BINDING=ollama
    export LLM_BINDING_HOST="${OLLAMA_HOST:-http://host.docker.internal:11434}"
    export EMBEDDING_BINDING=ollama
    export EMBEDDING_BINDING_HOST="${OLLAMA_HOST:-http://host.docker.internal:11434}"
fi

export EMBEDDING_MODEL="${EMBEDDING_MODEL:-nomic-embed-text}"
export EMBEDDING_DIM="${EMBEDDING_DIM:-768}"
export RAG_DIR="${RAG_DIR:-/app/rag_data}"
export MAX_ASYNC="${MAX_ASYNC:-2}"
export MAX_TOKENS="${MAX_TOKENS:-4096}"
export LOG_LEVEL="${LOG_LEVEL:-INFO}"
export TOKEN_SECRET="${TOKEN_SECRET:-change-me}"
export JWT_ALGORITHM="${JWT_ALGORITHM:-HS256}"
export AUTH_ACCOUNTS="${AUTH_ACCOUNTS:-admin:admin123}"

echo "  LLM:        ${LLM_BINDING}://${LLM_MODEL}"
echo "  Embedding:  ${EMBEDDING_BINDING}://${EMBEDDING_MODEL} (dim=${EMBEDDING_DIM})"
echo "  Auth:       ${AUTH_ACCOUNTS%%:*}:***"
echo "  Data dir:   ${RAG_DIR}"
echo "  Listening:  0.0.0.0:9621"
echo "======================================"

exec python -m lightrag.api.lightrag_server --host 0.0.0.0 --port 9621
