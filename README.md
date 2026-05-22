# HoanlenRAG 🕸️

[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://www.docker.com)
[![LightRAG](https://img.shields.io/badge/LightRAG-✓-6366f1)](https://github.com/HKUDS/LightRAG)
[![Python](https://img.shields.io/badge/Python-3.11-3776AB?logo=python&logoColor=white)](https://python.org)
[![Nginx](https://img.shields.io/badge/Nginx-Reverse--Proxy-009639?logo=nginx&logoColor=white)](https://nginx.org)
[![Ollama](https://img.shields.io/badge/Ollama-Local-orange)](https://ollama.com)
[![DeepSeek](https://img.shields.io/badge/DeepSeek-API-4A6CF7)](https://deepseek.com)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

**A production-grade enterprise RAG (Retrieval-Augmented Generation) knowledge base system** powered by LightRAG knowledge graphs and Docker containerization. Deploy anywhere — from a local GPU workstation to a cloud VM.

> 🇨🇳 基于 LightRAG + Docker 的企业级知识库问答系统。支持知识图谱增强检索，一键部署，开箱即用。

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| 🧠 **Knowledge Graph RAG** | LightRAG builds entity-relation graphs from documents — far better than naive vector search for cross-document reasoning |
| 🔀 **4 Query Modes** | Hybrid / Local / Global / Naive — choose between speed, accuracy, or comprehensive analysis |
| 🐳 **Docker Compose** | Two-service architecture (LightRAG API + Nginx) with health checks, auto-restart, and rate limiting |
| 🖥️ **Dual Backend Mode** | Switch between **local Ollama** (GPU, data stays on-prem) or **cloud API** (DeepSeek, no GPU needed) |
| 🔐 **Enterprise Security** | JWT authentication, Nginx rate limiting, security headers, HTTPS-ready |
| 📊 **Admin Web UI** | Built-in management dashboard for document uploads, processing status, and account management |
| 🛠️ **Ops Toolbox** | Backup/restore scripts, health monitoring, log management — for both Windows and Linux |
| 🌐 **Branded Employee Portal** | A clean, responsive chat interface for end users with Markdown rendering and typewriter effect |

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────┐
│                    Nginx :80                         │
│  ┌──────────┐  ┌──────────────┐  ┌──────────────┐  │
│  │ Static   │  │ Reverse Proxy│  │ Rate Limiter │  │
│  │ Assets   │  │ /api/* → API │  │ login/query  │  │
│  └──────────┘  └──────┬───────┘  └──────────────┘  │
└────────────────────────┼────────────────────────────┘
                         │
              ┌──────────▼──────────┐
              │  LightRAG API :9621 │
              │  ┌────────────────┐ │
              │  │ JWT Auth       │ │
              │  ├────────────────┤ │
              │  │ Query Engine   │ │── 4 modes: hybrid/local/global/naive
              │  ├────────────────┤ │
              │  │ Knowledge Graph│ │
              │  └───────┬────────┘ │
              └──────────┼──────────┘
                         │
        ┌────────────────┼────────────────┐
        │                │                │
  ┌─────▼──────┐  ┌──────▼───────┐  ┌────▼──────┐
  │ Ollama     │  │ DeepSeek API │  │ Doc Store │
  │ (local GPU)│  │ (cloud)      │  │ (Volume)  │
  └────────────┘  └──────────────┘  └───────────┘
```

### Tech Stack

| Layer | Technology |
|-------|-----------|
| **RAG Engine** | [LightRAG](https://github.com/HKUDS/LightRAG) (HKUDS) — graph-based retrieval |
| **LLM Backend** | Ollama (local) or DeepSeek API / OpenAI-compatible (cloud) |
| **Embeddings** | `nomic-embed-text` via Ollama or cloud embedding API |
| **Frontend** | Pure HTML/CSS/JS employee portal (no framework needed) |
| **API Gateway** | Nginx → reverse proxy, rate limiting, SSL termination |
| **Containerization** | Docker Compose (multi-service orchestration) |
| **Auth** | JWT (HS256) with OAuth2 password flow |
| **Runtime** | Python 3.11 (slim) |

---

## 🚀 Quick Start

### Prerequisites

- **Docker** (Desktop for Windows, Engine for Linux)
- For **local mode**: [Ollama](https://ollama.com) with models:
  ```bash
  ollama pull deepseek-r1:14b   # ~9GB, or use a smaller model
  ollama pull nomic-embed-text  # ~270MB, required
  ```
- For **cloud mode**: A [DeepSeek](https://platform.deepseek.com) API key (or any OpenAI-compatible provider)

### One-Click Deploy

```bash
# 1. Clone
git clone https://github.com/hoanlen/HoanlenRAG.git
cd HoanlenRAG

# 2. Configure
cp .env.example .env
# Edit .env: set TOKEN_SECRET, optionally DEPLOY_MODE

# 3. Deploy
# Windows:
./deploy.ps1

# Linux:
chmod +x deploy.sh && ./deploy.sh
```

### What You Get

```
Employee Portal:  http://localhost          ← Chat with your knowledge base
Admin Dashboard:  http://localhost/api/webui ← Upload docs, manage accounts
Swagger API:      http://localhost/api/docs  ← Explore the API
```

---

## 🔧 Configuration

| Variable | Description | Default |
|----------|-------------|---------|
| `DEPLOY_MODE` | `local` (Ollama) or `cloud` (DeepSeek API) | `local` |
| `NGINX_PORT` | External HTTP port | `80` |
| `AUTH_ACCOUNTS` | Comma-separated `user:pass` pairs | `admin:admin123` |
| `TOKEN_SECRET` | JWT signing secret (**change this!**) | random |
| `LLM_MODEL` | Ollama model for local mode | `deepseek-r1:14b` |
| `CLOUD_LLM_MODEL` | API model for cloud mode | `deepseek-chat` |
| `MAX_TOKENS` | Max context length | `4096` |

### Switch Between Local / Cloud

```bash
# .env
DEPLOY_MODE=local   # → uses Ollama on host machine
DEPLOY_MODE=cloud   # → uses DeepSeek API (set LLM_BINDING_API_KEY env var)

# Then restart:
docker compose down && docker compose up -d
```

### Use a Smaller Model

If GPU memory is tight:

```bash
ollama pull qwen2.5:7b          # ~4.7GB, excellent Chinese support
# Then set LLM_MODEL=qwen2.5:7b in .env
```

---

## 📁 Project Structure

```
HoanlenRAG/
├── docker-compose.yml          # Service orchestration
├── .env.example                # Configuration template
├── deploy.ps1                  # Windows deploy script
├── deploy.sh                   # Linux deploy script
├── docker/
│   ├── Dockerfile              # Python 3.11-slim image
│   ├── entrypoint.sh           # Auto-switch local/cloud mode
│   └── requirements.txt        # Python deps (lightrag-hku[api])
├── nginx/
│   ├── nginx.conf              # Reverse proxy + rate limiting + security
│   └── portal/
│       └── index.html          # Employee chat interface
├── scripts/
│   ├── manage.ps1              # Windows ops toolbox
│   └── manage.sh               # Linux ops toolbox (backup/restore/monitor)
├── sample_docs/                # Example documents for demo
└── .gitignore
```

---

## 🧪 Query Modes

LightRAG offers four distinct retrieval strategies:

| Mode | Best For | How It Works |
|------|----------|-------------|
| **Hybrid** 🔀 | Everyday queries | Combines graph relations + vector similarity — recommended default |
| **Local** 📍 | Specific clauses, numbers | Focuses on closely related entities and paragraphs |
| **Global** 🌐 | Cross-document summaries | Traverses the knowledge graph for macro-level insights |
| **Naive** 📄 | Speed-critical lookups | Pure vector search, no graph traversal |

Users can switch modes in the sidebar of the employee portal.

---

## 📚 Importing Documents

1. Open **Admin Dashboard** → http://localhost/api/webui
2. Log in (default: `admin` / `admin123`)
3. Go to **Document Management** → upload files (TXT, PDF, DOCX, MD)
4. Wait for processing to complete (`pending` → `completed`)
5. Start querying from the employee portal

> ⏱️ First-time processing is slower — LightRAG's LLM builds entity-relation graphs. Subsequent queries are fast.

---

## 🛠️ Operations

```bash
# View logs
docker compose logs -f lightrag

# Restart services
docker compose restart

# Backup knowledge base
docker compose stop lightrag
# ... copy rag_data/ directory
docker compose start lightrag

# Built-in ops menu
.\scripts\manage.ps1   # Windows
./scripts/manage.sh     # Linux
```

### Built-in Safeguards

- ✅ **Docker health checks** — auto-restart on failure
- ✅ **Nginx rate limiting** — 5 req/min on login, 10 req/s on API
- ✅ **30-second health monitoring** — `/health` endpoint
- ✅ **Security headers** — X-Frame-Options, XSS protection, CSP-ready

---

## 📋 Deployment Scenarios

| Environment | GPU? | Recommended Mode | Setup Time |
|-------------|------|-----------------|------------|
| Windows Workstation (RTX 3060+) | ✅ | `local` (Ollama) | ~10 min |
| Linux Cloud Server (Alibaba/Tencent/AWS) | ❌ | `cloud` (DeepSeek API) | ~5 min |
| Linux Server with GPU | ✅ | `local` (Ollama) | ~10 min |
| Any server, limited budget | ❌ | `cloud` (cheap API) | ~5 min |

---

## 🔒 Security Checklist

- [ ] Change `TOKEN_SECRET` to a random 32+ character string
- [ ] Change default admin password
- [ ] Never commit `.env` to Git (`.gitignore` already configured)
- [ ] Enable HTTPS in production (Let's Encrypt + Certbot)
- [ ] Set API keys via environment variables, not in files
- [ ] Regularly backup `rag_data/`

---

## 🗺️ Roadmap

- [ ] **Multi-tenant support** — isolated knowledge bases per team
- [ ] **Document-level RBAC** — restrict access by document
- [ ] **Conversation history** — persistent chat logs
- [ ] **Streaming responses** — real-time answer output
- [ ] **PDF/image analysis** — multimodal document support
- [ ] **UI theming** — customizable branding

---

## 🤝 Contributing

This is a personal portfolio project, but feedback and ideas are welcome! Feel free to:

- Open an [issue](https://github.com/hoanlen/HoanlenRAG/issues) for bugs or suggestions
- Fork and experiment with your own enhancements
- Reach out if you have questions about the architecture

---

## 📖 License

MIT License — feel free to use, modify, and learn from this project.

---

## 🙏 Acknowledgements

- [LightRAG](https://github.com/HKUDS/LightRAG) by HKUDS — the core RAG engine
- [Ollama](https://ollama.com) — local LLM runtime
- [DeepSeek](https://deepseek.com) — affordable cloud LLM API

---

*Built with ❤️ by Hoanlen*
