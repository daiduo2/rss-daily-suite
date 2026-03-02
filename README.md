# RSS Daily Suite

个性化 RSS 日报系统模板

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Docker](https://img.shields.io/badge/Docker-Ready-blue.svg)](https://www.docker.com/)
[![OpenClaw](https://img.shields.io/badge/OpenClaw-Compatible-green.svg)](https://openclaw.dev)

## 简介

RSS Daily Suite 是一个智能化的个性化 RSS 日报系统。它通过 AI 驱动，根据你的阅读偏好自动筛选、评分、摘要和推送每日最相关的文章。

## 特性

- **AI 驱动** - 智能评分算法，自动筛选高质量内容
- **微信公众号** - 支持微信公众号 RSS 订阅（通过 WeWeChat）
- **自进化** - 根据你的反馈自动优化推荐算法
- **多渠道推送** - 支持 Telegram、Discord、Slack、邮件等多种推送方式
- **Docker 部署** - 一键启动，简单便捷
- **中文摘要** - 自动生成中文内容摘要
- **个性化配置** - 灵活的兴趣领域和信源分级配置

## 架构

```
┌─────────────────────────────────────────────────────────────────┐
│                        RSS Daily Suite                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐      │
│  │   Miniflux   │    │  WeWeChat    │    │    RSSHub    │      │
│  │  RSS Reader  │    │ WeChat to RSS│    │ RSS Generator│      │
│  └──────┬───────┘    └──────┬───────┘    └──────┬───────┘      │
│         │                   │                   │              │
│         └───────────────────┼───────────────────┘              │
│                             │                                  │
│                             ▼                                  │
│                  ┌──────────────────────┐                     │
│                  │   Miniflux MCP       │                     │
│                  │   Server (API)       │                     │
│                  └──────────┬───────────┘                     │
│                             │                                  │
│                             ▼                                  │
│                  ┌──────────────────────┐                     │
│                  │   OpenClaw Skills    │                     │
│                  │  - rss-collector     │                     │
│                  │  - rss-feedback      │                     │
│                  └──────────┬───────────┘                     │
│                             │                                  │
│              ┌──────────────┼──────────────┐                  │
│              ▼              ▼              ▼                  │
│       ┌──────────┐   ┌──────────┐   ┌──────────┐             │
│       │ USER.md  │   │channels. │   │~/Documents│             │
│       │(偏好配置)│   │  yml     │   │/RSS-Daily │             │
│       └──────────┘   └──────────┘   └──────────┘             │
│                                          │                    │
│                                          ▼                    │
│                              ┌──────────────────────┐        │
│                              │   Push Channels      │        │
│                              │ (Telegram/Discord/   │        │
│                              │  Slack/Email)        │        │
│                              └──────────────────────┘        │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## 快速开始

### 1. 使用模板创建仓库

点击 GitHub 右上角的 "Use this template" 按钮创建你的副本。

### 2. 克隆仓库

```bash
git clone https://github.com/YOUR_USERNAME/rss-daily-suite.git
cd rss-daily-suite
```

### 3. 初始化项目

```bash
make init
```

这将：
- 检查 Docker 和 Docker Compose 依赖
- 创建配置文件（`.env`, `USER.md`, `channels.yml`, `feeds.opml`）
- 安装并构建 MCP Server

### 4. 配置

编辑以下文件：

```bash
# 1. 基础设施配置
vim infrastructure/.env

# 2. 阅读偏好
vim config/USER.md

# 3. 推送渠道（可选）
vim config/channels.yml
```

### 5. 启动服务

```bash
make up
```

访问 http://localhost:8080 使用 Miniflux Web 界面。

## 目录结构

```
rss-daily-suite/
├── README.md                 # 本文件
├── Makefile                  # 常用命令
├── config/                   # 用户配置
│   ├── USER.md              # 阅读偏好配置
│   ├── USER.md.template     # 配置模板
│   ├── channels.yml         # 推送渠道配置
│   ├── feeds.opml           # RSS 订阅列表
│   └── ...
├── infrastructure/           # 基础设施
│   ├── docker-compose.yml   # Miniflux + PostgreSQL
│   ├── docker-compose.wewechat.yml  # WeWeChat
│   ├── docker-compose.rsshub.yml    # RSSHub
│   ├── setup.sh             # 初始化脚本
│   └── mcp-server/          # Miniflux MCP Server
├── openclaw/                # OpenClaw 配置
│   ├── cron/                # 定时任务
│   │   ├── rss-daily.yml    # 每日日报任务
│   │   └── rss-feedback.yml # 每周反馈任务
│   └── skills/              # Skill 定义
│       ├── rss-collector/
│       └── rss-feedback/
├── scripts/                 # 辅助脚本
│   ├── health-check.sh      # 健康检查
│   └── import-wechat-feeds.sh  # 导入微信订阅
└── docs/                    # 详细文档
    ├── 01-quick-start.md    # 快速开始
    ├── 02-customization.md  # 自定义指南
    ├── 03-wechat-setup.md   # 微信设置
    └── 04-architecture.md   # 架构文档
```

## 常用命令

| 命令 | 描述 |
|------|------|
| `make init` | 初始化项目 |
| `make up` | 启动所有服务 |
| `make down` | 停止所有服务 |
| `make up-wechat` | 启动 WeWeChat（微信公众号） |
| `make up-rsshub` | 启动 RSSHub |
| `make setup-wechat` | 配置 WeWeChat |
| `make import-feeds` | 导入订阅源到 Miniflux |
| `make test` | 运行健康检查 |
| `make logs` | 查看服务日志 |
| `make backup` | 备份数据 |
| `make clean` | 清理容器和数据 |

## 详细文档

- [01-quick-start.md](docs/01-quick-start.md) - 详细快速开始指南
- [02-customization.md](docs/02-customization.md) - 自定义配置指南
- [03-wechat-setup.md](docs/03-wechat-setup.md) - 微信公众号设置
- [04-architecture.md](docs/04-architecture.md) - 系统架构详解

## 依赖

- [Docker](https://www.docker.com/) 20.10+
- [Docker Compose](https://docs.docker.com/compose/) 2.0+
- [OpenClaw CLI](https://openclaw.dev) (可选，用于定时任务)

## 许可证

MIT License - 详见 [LICENSE](LICENSE) 文件

---

**RSS Daily Suite** - 让信息为你服务，而非淹没你
