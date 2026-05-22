#!/bin/bash
# HoanlenRAG Cloud - 运维工具集
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

menu() {
    echo ""
    echo -e "${CYAN}====================================${NC}"
    echo -e "${CYAN}  HoanlenRAG Cloud - 运维工具箱${NC}"
    echo -e "${CYAN}====================================${NC}"
    echo ""
    echo "  1) 查看服务状态"
    echo "  2) 查看实时日志"
    echo "  3) 重启服务"
    echo "  4) 备份知识库数据"
    echo "  5) 恢复知识库数据"
    echo "  6) 清理旧日志"
    echo "  7) 进入后端容器"
    echo "  8) 健康检查"
    echo "  9) 更新 LightRAG 版本"
    echo "  0) 退出"
    echo ""
    read -p "  请选择 [0-9]: " choice

    case $choice in
        1) status ;;
        2) logs ;;
        3) restart ;;
        4) backup ;;
        5) restore ;;
        6) clean_logs ;;
        7) shell ;;
        8) health ;;
        9) update ;;
        0) exit 0 ;;
        *) echo -e "${RED}无效选择${NC}"; menu ;;
    esac
}

status() {
    echo ""
    echo -e "${CYAN}── 服务状态 ──${NC}"
    cd "$ROOT" && docker compose ps
    echo ""
    echo -e "${CYAN}── 资源占用 ──${NC}"
    docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}" $(docker compose ps -q) 2>/dev/null || true
    echo ""
    echo -e "${CYAN}── 知识库统计 ──${NC}"
    if [ -f "$ROOT/rag_data/kv_store_doc_status.json" ]; then
        python3 -c "
import json
with open('$ROOT/rag_data/kv_store_doc_status.json') as f:
    docs = json.load(f)
total = len(docs)
done = sum(1 for d in docs.values() if d.get('status') == 'processed')
print(f'  文档总数: {total}')
print(f'  已处理:   {done}')
print(f'  处理中:   {total - done}')
" 2>/dev/null || echo "  无法读取知识库状态"
    else
        echo "  知识库为空"
    fi
    read -p "  按回车返回..."; menu
}

logs() {
    cd "$ROOT"
    echo -e "${CYAN}实时日志（Ctrl+C 退出）${NC}"
    docker compose logs -f --tail=100
    menu
}

restart() {
    cd "$ROOT"
    echo -e "${YELLOW}重启服务...${NC}"
    docker compose restart
    echo -e "${GREEN}重启完成${NC}"
    read -p "按回车返回..."; menu
}

backup() {
    BACKUP_DIR="$ROOT/backups"
    mkdir -p "$BACKUP_DIR"
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    BACKUP_FILE="$BACKUP_DIR/rag_backup_${TIMESTAMP}.tar.gz"

    echo -e "${CYAN}备份知识库数据...${NC}"

    # Stop lightrag temporarily for consistent backup
    echo "  暂停后端服务..."
    cd "$ROOT" && docker compose stop lightrag

    echo "  打包数据..."
    tar -czf "$BACKUP_FILE" -C "$ROOT" rag_data/ 2>/dev/null || {
        # Windows Docker可能用volume，直接从volume备份
        docker run --rm -v hoanlenrag_cloud_rag_data:/data -v "$BACKUP_DIR:/backup" alpine \
            tar -czf "/backup/rag_backup_${TIMESTAMP}.tar.gz" -C /data . 2>/dev/null
    }

    # Restart
    cd "$ROOT" && docker compose start lightrag

    SIZE=$(du -h "$BACKUP_FILE" 2>/dev/null | cut -f1)
    echo -e "${GREEN}备份完成: ${BACKUP_FILE} (${SIZE})${NC}"

    # Clean old backups (keep last 7)
    ls -t "$BACKUP_DIR"/rag_backup_*.tar.gz 2>/dev/null | tail -n +8 | xargs rm -f 2>/dev/null || true

    read -p "按回车返回..."; menu
}

restore() {
    BACKUP_DIR="$ROOT/backups"
    if [ ! -d "$BACKUP_DIR" ] || [ -z "$(ls -A "$BACKUP_DIR"/*.tar.gz 2>/dev/null)" ]; then
        echo -e "${RED}没有找到备份文件${NC}"
        read -p "按回车返回..."; menu
        return
    fi

    echo -e "${CYAN}可用备份:${NC}"
    ls -1t "$BACKUP_DIR"/rag_backup_*.tar.gz 2>/dev/null | head -10 | nl
    echo ""
    read -p "输入序号恢复（0 取消）: " idx

    if [ "$idx" = "0" ] || [ -z "$idx" ]; then
        menu; return
    fi

    FILE=$(ls -1t "$BACKUP_DIR"/rag_backup_*.tar.gz 2>/dev/null | sed -n "${idx}p")
    if [ -z "$FILE" ]; then
        echo -e "${RED}无效序号${NC}"
        read -p "按回车返回..."; menu
        return
    fi

    echo -e "${YELLOW}警告：将覆盖当前知识库数据！${NC}"
    read -p "确认恢复？(yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        menu; return
    fi

    cd "$ROOT" && docker compose down lightrag
    rm -rf "$ROOT/rag_data"/*
    tar -xzf "$FILE" -C "$ROOT/"
    cd "$ROOT" && docker compose up -d lightrag
    echo -e "${GREEN}恢复完成${NC}"
    read -p "按回车返回..."; menu
}

clean_logs() {
    cd "$ROOT"
    echo -e "${CYAN}清理日志...${NC}"
    find nginx/logs -name "*.log" -mtime +7 -delete 2>/dev/null || true
    docker compose exec -T lightrag find /app -name "*.log" -mtime +7 -delete 2>/dev/null || true
    echo -e "${GREEN}清理完成（保留了最近 7 天日志）${NC}"
    read -p "按回车返回..."; menu
}

shell() {
    cd "$ROOT"
    echo -e "${CYAN}进入 lightrag 容器（exit 退出）${NC}"
    docker compose exec lightrag /bin/bash 2>/dev/null || docker compose exec lightrag /bin/sh
    menu
}

health() {
    echo ""
    echo -e "${CYAN}── 健康检查 ──${NC}"

    # Nginx
    if curl -s --max-time 3 http://localhost/health > /dev/null 2>&1; then
        echo -e "  Nginx:    ${GREEN}OK${NC}"
    else
        echo -e "  Nginx:    ${RED}FAIL${NC}"
    fi

    # LightRAG
    if curl -s --max-time 3 http://localhost/api/auth-status > /dev/null 2>&1; then
        echo -e "  LightRAG: ${GREEN}OK${NC}"
    else
        echo -e "  LightRAG: ${RED}FAIL${NC}"
        echo -e "  ${YELLOW}提示: docker compose logs lightrag --tail 20 查看错误${NC}"
    fi

    # Disk
    DISK=$(df -h "$ROOT" | tail -1 | awk '{print $5 " used (" $4 " free)"}')
    echo -e "  磁盘:     $DISK"

    # Memory
    if command -v free &> /dev/null; then
        MEM=$(free -h | awk '/^Mem:/ {print $3 "/" $2}')
        echo -e "  内存:     $MEM"
    fi

    echo ""
    read -p "按回车返回..."; menu
}

update() {
    cd "$ROOT"
    echo -e "${YELLOW}更新 LightRAG 到最新版本...${NC}"
    docker compose build --no-cache lightrag
    docker compose up -d lightrag
    echo -e "${GREEN}更新完成${NC}"
    read -p "按回车返回..."; menu
}

menu
