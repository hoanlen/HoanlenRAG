#!/bin/bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

step()  { echo -e "${CYAN}  >> $1${NC}"; }
ok()    { echo -e "${GREEN}  [OK] $1${NC}"; }
warn()  { echo -e "${YELLOW}  [!!] $1${NC}"; }
fail()  { echo -e "${RED}  [XX] $1${NC}"; exit 1; }

echo ""
echo -e "${CYAN}  ============================================${NC}"
echo -e "${CYAN}  HoanlenRAG Cloud - Linux 一键部署${NC}"
echo -e "${CYAN}  ============================================${NC}"
echo ""

# 1. Check Docker
step "检查 Docker..."
if ! command -v docker &> /dev/null; then
    fail "未检测到 Docker，请先安装：curl -fsSL https://get.docker.com | sh"
fi
if ! docker info &> /dev/null; then
    fail "Docker 未运行或无权限，请执行: sudo systemctl start docker && sudo usermod -aG docker \$USER"
fi
ok "Docker 已就绪"

# 2. Check docker compose
step "检查 Docker Compose..."
if docker compose version &> /dev/null; then
    ok "Docker Compose 已就绪"
else
    fail "需要 Docker Compose v2+，请升级 Docker"
fi

# 3. Check .env
step "检查配置文件..."
if [ ! -f ".env" ]; then
    warn ".env 不存在，从模板创建..."
    if [ -f ".env.example" ]; then
        cp .env.example .env
    fi
    if [ ! -f ".env" ]; then
        fail "请先创建 .env 配置文件"
    fi
fi
ok "配置文件就绪"

# 4. Read deploy mode
MODE=$(grep -E '^\s*DEPLOY_MODE\s*=' .env | tail -1 | sed 's/.*=\s*//' | tr -d '[:space:]')
MODE=${MODE:-local}

# 5. Local mode: check Ollama
if [ "$MODE" = "local" ]; then
    step "检查 Ollama（本地模式）..."
    if curl -s --max-time 3 http://localhost:11434 > /dev/null 2>&1; then
        ok "Ollama 服务正在运行"
    else
        warn "Ollama 未检测到，请确保 Ollama 已安装并运行"
        echo "    安装: curl -fsSL https://ollama.com/install.sh | sh"
        echo "    拉模型: ollama pull deepseek-r1:14b && ollama pull nomic-embed-text"
    fi
else
    step "云端 API 模式..."
    if [ -n "$LLM_BINDING_API_KEY" ]; then
        ok "LLM_BINDING_API_KEY 已设置"
    else
        warn "LLM_BINDING_API_KEY 未设置，请通过环境变量配置 DeepSeek API Key"
        echo "    export LLM_BINDING_API_KEY='sk-xxx'"
    fi
fi

# 6. Create directories
step "创建运行时目录..."
mkdir -p nginx/logs sample_docs
ok "目录就绪"

# 7. Copy sample docs if empty
if [ -z "$(ls -A sample_docs 2>/dev/null)" ]; then
    warn "sample_docs 为空，请放入文档文件（支持 txt/pdf/docx/md）"
fi

# 8. Build and start
step "构建 Docker 镜像..."
docker compose build --no-cache
ok "镜像构建完成"

step "启动服务..."
docker compose up -d
ok "容器已启动"

# 9. Wait for ready
step "等待服务就绪（最多 90 秒）..."
for i in $(seq 1 30); do
    if curl -s --max-time 2 http://localhost/health > /dev/null 2>&1; then
        ok "服务就绪"
        break
    fi
    sleep 3
done

# 10. Display info
NGINX_PORT=$(grep -E '^\s*NGINX_PORT\s*=' .env | tail -1 | sed 's/.*=\s*//' | tr -d '[:space:]')
NGINX_PORT=${NGINX_PORT:-80}

SERVER_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
[ -z "$SERVER_IP" ] && SERVER_IP=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v 127.0.0.1 | head -1)
[ -z "$SERVER_IP" ] && SERVER_IP="服务器IP"

echo ""
echo -e "${GREEN}  ============================================${NC}"
echo -e "${GREEN}  部署成功！${NC}"
echo -e "${GREEN}  ============================================${NC}"
echo -e "  员工知识库:  ${CYAN}http://localhost:${NGINX_PORT}${NC}"
echo -e "  局域网访问:  ${CYAN}http://${SERVER_IP}:${NGINX_PORT}${NC}"
echo -e "  管理后台:    ${CYAN}http://localhost:${NGINX_PORT}/api/webui${NC}"
echo -e "  Swagger API: ${CYAN}http://localhost:${NGINX_PORT}/api/docs${NC}"
echo ""
echo -e "  常用命令:"
echo -e "    ${NC}docker compose logs -f    查看日志${NC}"
echo -e "    ${NC}docker compose restart    重启服务${NC}"
echo -e "    ${NC}docker compose down       停止服务${NC}"
echo -e "    ${NC}docker compose up -d      启动服务${NC}"
echo ""
echo -e "  部署模式: ${CYAN}${MODE}${NC}"
echo -e "  文档目录: ${CYAN}${ROOT}/sample_docs${NC}"
echo -e "${GREEN}  ============================================${NC}"
