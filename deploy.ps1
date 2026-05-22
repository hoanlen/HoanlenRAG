# HoanlenRAG Cloud - Windows Docker 一键部署
# 前置要求：Docker Desktop 已安装并运行
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

function Step($msg) { Write-Host "  >> $msg" -ForegroundColor Cyan }
function OK($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Warn($msg) { Write-Host "  [!!] $msg" -ForegroundColor Yellow }
function Fail($msg) { Write-Host "  [XX] $msg" -ForegroundColor Red; Read-Host "按回车退出"; exit 1 }

Write-Host ""
Write-Host "  ============================================" -ForegroundColor Cyan
Write-Host "  HoanlenRAG Cloud - Windows 一键部署" -ForegroundColor Cyan
Write-Host "  ============================================" -ForegroundColor Cyan
Write-Host ""

# ── 1. 检查 Docker ──
Step "检查 Docker Desktop..."
try {
    $null = docker version 2>&1
    OK "Docker 已就绪"
} catch {
    Fail "未检测到 Docker，请先安装 Docker Desktop：https://www.docker.com/products/docker-desktop"
}

# ── 2. 检查 .env ──
Step "检查配置文件..."
if (-not (Test-Path ".env")) {
    Warn ".env 不存在，从模板创建..."
    Copy-Item ".env.example" ".env" -ErrorAction SilentlyContinue
    if (-not (Test-Path ".env")) {
        Fail "请先创建 .env 配置文件"
    }
}
OK "配置文件就绪"

# ── 3. 读取配置，判断模式 ──
$lines = Get-Content .env | Where-Object { $_ -match '^\s*[^#]' }
$mode = "local"
foreach ($line in $lines) {
    if ($line -match 'DEPLOY_MODE\s*=\s*(.+)') {
        $mode = $Matches[1].Trim()
    }
}

# ── 4. 本地模式：检查 Ollama ──
if ($mode -eq "local") {
    Step "检查 Ollama（本地模式）..."
    try {
        $r = Invoke-WebRequest -Uri "http://localhost:11434" -TimeoutSec 3 -UseBasicParsing -ErrorAction Stop
        OK "Ollama 服务正在运行"
    } catch {
        Warn "Ollama 未检测到，请确保 Ollama 已安装并运行"
        Write-Host "    下载地址: https://ollama.com/download"
        Write-Host "    启动后执行: ollama pull deepseek-r1:14b && ollama pull nomic-embed-text"
    }
} else {
    Step "云端 API 模式..."
    if ($env:LLM_BINDING_API_KEY) {
        OK "LLM_BINDING_API_KEY 已设置"
    } else {
        Warn "LLM_BINDING_API_KEY 未设置，请通过系统环境变量配置 DeepSeek API Key"
        Write-Host "    注册地址: https://platform.deepseek.com"
        Write-Host "    PowerShell 设置: `$env:LLM_BINDING_API_KEY='sk-xxx'"
    }
}

# ── 5. 创建必要目录 ──
Step "创建运行时目录..."
$dirs = @("nginx\logs", "sample_docs")
foreach ($d in $dirs) {
    $p = Join-Path $root $d
    if (-not (Test-Path $p)) {
        New-Item -ItemType Directory -Path $p -Force | Out-Null
    }
}
OK "目录就绪"

# ── 6. 构建并启动 ──
Step "构建 Docker 镜像..."
docker compose build --no-cache
if ($LASTEXITCODE -ne 0) { Fail "Docker 构建失败" }
OK "镜像构建完成"

Step "启动服务..."
docker compose up -d
if ($LASTEXITCODE -ne 0) { Fail "服务启动失败" }

# ── 7. 等待就绪 ──
Step "等待服务就绪..."
$maxWait = 60
$waited = 0
while ($waited -lt $maxWait) {
    try {
        $r = Invoke-WebRequest -Uri "http://localhost/health" -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
        if ($r.StatusCode -eq 200) { break }
    } catch {}
    Start-Sleep -Seconds 3
    $waited += 3
}
if ($waited -ge $maxWait) {
    Warn "服务启动较慢，请稍后手动检查"
} else {
    OK "服务就绪"
}

# ── 8. 显示访问地址 ──
$nginxPort = 80
foreach ($line in $lines) {
    if ($line -match 'NGINX_PORT\s*=\s*(.+)') { $nginxPort = $Matches[1].Trim() }
}

Write-Host ""
Write-Host "  ============================================" -ForegroundColor Green
Write-Host "  部署成功！" -ForegroundColor Green
Write-Host "  ============================================" -ForegroundColor Green
Write-Host "  员工知识库:  http://localhost:$nginxPort" -ForegroundColor Green
Write-Host "  管理后台:    http://localhost:$nginxPort/api/webui" -ForegroundColor Green
Write-Host "  Swagger API: http://localhost:$nginxPort/api/docs" -ForegroundColor Green

$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch "^127" -and $_.IPAddress -notmatch "^169" } | Select-Object -First 1).IPAddress
if ($ip) {
    Write-Host ""
    Write-Host "  局域网访问:  http://${ip}:$nginxPort" -ForegroundColor Cyan
    Write-Host "  （其他员工用这个地址）" -ForegroundColor Yellow
}
Write-Host ""
Write-Host "  常用命令:" -ForegroundColor White
Write-Host "    docker compose logs -f    查看日志" -ForegroundColor Gray
Write-Host "    docker compose restart    重启服务" -ForegroundColor Gray
Write-Host "    docker compose down       停止服务" -ForegroundColor Gray
Write-Host "    docker compose up -d      启动服务" -ForegroundColor Gray
Write-Host ""
Write-Host "  部署模式: $mode" -ForegroundColor Gray
Write-Host "  文档目录: $root\sample_docs" -ForegroundColor Gray
Write-Host "  ============================================" -ForegroundColor Green
