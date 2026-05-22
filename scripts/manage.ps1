# HoanlenRAG Cloud - Windows 运维工具箱
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location (Split-Path -Parent $root)

function Menu {
    Clear-Host
    Write-Host ""
    Write-Host "  ====================================" -ForegroundColor Cyan
    Write-Host "  HoanlenRAG Cloud - 运维工具箱" -ForegroundColor Cyan
    Write-Host "  ====================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  1) 查看服务状态"
    Write-Host "  2) 查看日志"
    Write-Host "  3) 重启服务"
    Write-Host "  4) 备份知识库数据"
    Write-Host "  5) 清理旧日志"
    Write-Host "  6) 健康检查"
    Write-Host "  7) 重新构建并部署"
    Write-Host "  0) 退出"
    Write-Host ""
    $choice = Read-Host "  请选择 [0-7]"

    switch ($choice) {
        "1" { Status }
        "2" { Logs }
        "3" { Restart }
        "4" { Backup }
        "5" { CleanLogs }
        "6" { Health }
        "7" { Rebuild }
        "0" { exit 0 }
        default { Menu }
    }
}

function Status {
    Write-Host ""
    Write-Host "── 容器状态 ──" -ForegroundColor Cyan
    docker compose ps
    Write-Host ""
    Write-Host "── 资源占用 ──" -ForegroundColor Cyan
    $ids = (docker compose ps -q) -join " "
    if ($ids) { docker stats --no-stream $ids }
    Write-Host ""
    Read-Host "按回车返回"
    Menu
}

function Logs {
    Write-Host "实时日志（Ctrl+C 退出，退出后自动返回菜单）" -ForegroundColor Yellow
    docker compose logs -f --tail=50
    Menu
}

function Restart {
    Write-Host "重启服务..." -ForegroundColor Yellow
    docker compose restart
    Write-Host "重启完成" -ForegroundColor Green
    Read-Host "按回车返回"
    Menu
}

function Backup {
    $backupDir = "$root\backups"
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $file = "$backupDir\rag_backup_${timestamp}.zip"

    Write-Host "备份知识库数据..." -ForegroundColor Cyan
    docker compose stop lightrag

    if (Test-Path "$root\rag_data") {
        Compress-Archive -Path "$root\rag_data\*" -DestinationPath $file -Force
    }

    docker compose start lightrag

    Write-Host "备份完成: $file" -ForegroundColor Green

    # 保留最近 7 个
    Get-ChildItem "$backupDir\rag_backup_*.zip" | Sort-Object LastWriteTime -Descending | Select-Object -Skip 7 | Remove-Item -Force
    Read-Host "按回车返回"
    Menu
}

function CleanLogs {
    Write-Host "清理日志..." -ForegroundColor Cyan
    if (Test-Path "$root\nginx\logs") {
        Get-ChildItem "$root\nginx\logs" -Recurse -File | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item -Force
    }
    Write-Host "清理完成" -ForegroundColor Green
    Read-Host "按回车返回"
    Menu
}

function Health {
    Write-Host ""
    Write-Host "── 健康检查 ──" -ForegroundColor Cyan
    try {
        $r = Invoke-WebRequest -Uri "http://localhost/health" -TimeoutSec 3 -UseBasicParsing
        Write-Host "  Nginx:    OK" -ForegroundColor Green
    } catch { Write-Host "  Nginx:    FAIL" -ForegroundColor Red }

    try {
        $r = Invoke-WebRequest -Uri "http://localhost/api/auth-status" -TimeoutSec 3 -UseBasicParsing
        Write-Host "  LightRAG: OK" -ForegroundColor Green
    } catch { Write-Host "  LightRAG: FAIL" -ForegroundColor Red }

    try {
        $r = Invoke-WebRequest -Uri "http://localhost:11434" -TimeoutSec 3 -UseBasicParsing
        Write-Host "  Ollama:   OK" -ForegroundColor Green
    } catch { Write-Host "  Ollama:   N/A (云端模式)" -ForegroundColor Gray }

    Write-Host ""
    Read-Host "按回车返回"
    Menu
}

function Rebuild {
    Write-Host "重新构建并部署..." -ForegroundColor Yellow
    docker compose build --no-cache lightrag
    docker compose up -d
    Write-Host "完成" -ForegroundColor Green
    Read-Host "按回车返回"
    Menu
}

Menu
