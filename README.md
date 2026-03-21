# CLIProxyAPI + CPA-Dashboard 统一部署

## 介绍

本项目将 [CLIProxyAPI](https://github.com/router-for-me/CLIProxyAPI) 和 CPA-Dashboard 整合到单一 Docker 容器中，实现零配置部署。

### 主要功能

- **CLIProxyAPI**: 提供 OpenAI/Gemini/Claude/Codex 兼容的 API 接口
- **CPA-Dashboard**: Web 控制面板，可视化管理服务和账户
  - 服务控制：启动/停止/重启 CLIProxyAPI
  - 账户管理：查看/添加/删除认证账户
  - 配额监控：实时查看各账户配额
  - 日志查看：实时查看运行日志

### 架构

```
┌─────────────────────────────────────┐
│  Docker Container                   │
│                                     │
│  ┌─────────────┐  ┌──────────────┐ │
│  │ supervisord │  │              │ │
│  │             │  │              │ │
│  │ ┌─────────┐ │  │ ┌──────────┐ │ │
│  │ │CLIProxy │ │◄─┼─│  CPA-    │ │ │
│  │ │API(Go)  │ │  │ │Dashboard │ │ │
│  │ └─────────┘ │  │ └──────────┘ │ │
│  └─────────────┘  └──────────────┘ │
│                                     │
│  共享卷: config.yaml, auths/, logs/ │
└─────────────────────────────────────┘
```

### 零配置特性

- `EXTERNAL_URL` 启动时自动检测
- `CPA_MANAGEMENT_KEY` 启动时自动生成并持久化
- `remote-management.secret-key` 自动配置（CPA-Dashboard 通过 Management API 控制 CLIProxyAPI）
- `auths/` 和 `logs/` 目录由 Docker 自动创建

## 安装

### 前置要求

- Docker 20.10+
- Docker Compose v2+

### 步骤

```bash
# 1. 克隆项目
git clone <repository-url> ~/cliproxy && cd ~/cliproxy

# 2. 启动（零配置）
docker compose up -d --build
```

首次启动会自动配置所有参数。

## 服务管理

### 启动服务

```bash
docker compose up -d --build
```

### 停止服务

```bash
docker compose down
```

### 重启服务

```bash
docker compose restart
```

### 查看状态

```bash
docker compose ps        # 容器状态
docker compose logs -f   # 实时日志
```

## 用法

### 访问地址

| 服务 | 地址 | 说明 |
|------|------|------|
| CPA-Dashboard | http://localhost:5000 | Web 控制面板 |
| CLIProxyAPI | http://localhost:8317 | API 端口 |
| API 文档 | http://localhost:8317/docs | OpenAPI 文档 |
| Management API | http://localhost:8317/v0/management | 底层管理接口 |

### 获取管理密钥

```bash
docker compose exec cliproxy-unified cat /root/.cli-proxy-api/.management_key
```

### 服务控制

```bash
# 查看状态
curl http://localhost:5000/api/service/status

# 停止/启动/重启
curl -X POST http://localhost:5000/api/service/stop
curl -X POST http://localhost:5000/api/service/start
curl -X POST http://localhost:5000/api/service/restart
```

### OAuth 添加账户

1. 访问 http://服务器IP:5000
2. 点击「账户管理」→「添加账户」
3. 选择 Provider 并完成 OAuth 认证

### 调用 Management API

```bash
# 获取密钥
KEY=$(docker compose exec -T cliproxy-unified cat /root/.cli-proxy-api/.management_key)

# 调用 API
curl -H "Authorization: Bearer $KEY" http://localhost:8317/v0/management/auth-files
```

## 部署

### 端口配置

| 端口 | 服务 | 说明 |
|------|------|------|
| 8317 | CLIProxyAPI | **主 API 端口** |
| 5000 | CPA-Dashboard | Web 控制面板 |
| 8085 | Gemini CLI | OAuth 回调 |
| 1455 | Codex | OAuth 回调 |
| 54545 | Claude | OAuth 回调 |
| 51121 | Antigravity | OAuth 回调 |
| 55998 | iFlow | OAuth 回调 |
| 11451 | 备用 | 备用回调端口 |

按需启用。编辑 `docker-compose.yml` 注释掉不需要的端口映射。

### 环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `EXTERNAL_URL` | 外部访问地址（OAuth 必须） | 自动检测 |
| `CPA_MANAGEMENT_KEY` | 管理密钥 | 自动生成 |
| `WEBUI_HOST` | Dashboard 监听地址 | 0.0.0.0 |
| `WEBUI_PORT` | Dashboard 端口 | 5000 |

### 共享存储

| 路径 | 说明 |
|------|------|
| `./config.yaml` | CLIProxyAPI 配置 |
| `./auths/` | 认证文件目录（含 `.management_key`） |
| `./logs/` | 日志文件目录 |

### 远程访问配置

`EXTERNAL_URL` 在启动时自动检测（默认行为）。如需覆盖自动检测的值，可在 `.env` 中配置：

```bash
echo "EXTERNAL_URL=http://你的服务器IP" >> .env
docker compose down && docker compose up -d
```

仅在自动检测的 IP 不正确（如多网卡环境返回内网 IP）时才需要手动配置。
