# RSS Daily Suite - 设计文档

## 项目背景

将现有的 OpenClaw RSS 收集 + 日报推送系统解耦，提炼成可复用的模板仓库，使团队成员能够快速部署自己的个性化日报系统。

---

## 架构概览

### 系统组件

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         RSS Daily Suite                                  │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌──────────────┐     ┌──────────────┐     ┌──────────────┐             │
│  │  WeWeChat    │────▶│   Miniflux   │────▶│  MCP Server  │             │
│  │ (微信公众号) │     │  (RSS Reader)│     │  (API Bridge)│             │
│  └──────────────┘     └──────────────┘     └──────────────┘             │
│                                                     │                    │
│  ┌──────────────┐     ┌──────────────┐             │                    │
│  │   RSSHub     │────▶│              │             │                    │
│  │ (其他RSS源)  │     │              │             ▼                    │
│  └──────────────┘     │              │     ┌──────────────┐             │
│                       │Docker Compose│     │   OpenClaw   │             │
│                       │              │────▶│   (Skills)   │             │
│                       │              │     └──────────────┘             │
│                       └──────────────┘              │                    │
│                                                     ▼                    │
│                                            ┌──────────────┐             │
│                                            │   推送渠道   │             │
│                                            │ (TG/Discord) │             │
│                                            └──────────────┘             │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## 组件详细说明

### 1. 基础设施层 (infrastructure/)

#### 1.1 Miniflux + PostgreSQL (核心)
- **作用**: RSS 聚合器，存储订阅源和文章
- **配置**: docker-compose.yml
- **端口**: 8080
- **数据持久化**: PostgreSQL 卷

#### 1.2 WeWeChat (可选)
- **作用**: 将微信公众号转换为 RSS feeds
- **配置**: docker-compose.wewechat.yml
- **与 Miniflux 关系**: WeWeChat 生成 RSS URL，Miniflux 订阅这些 URL

#### 1.3 RSSHub (可选)
- **作用**: 生成其他平台的 RSS 源（Twitter、Reddit 等）
- **配置**: docker-compose.rsshub.yml

#### 1.4 MCP Server
- **作用**: Miniflux API 的 MCP 协议封装
- **功能**: 获取未读文章、抓取全文、标记已读、搜索
- **位置**: infrastructure/mcp-server/

### 2. OpenClaw 层 (openclaw/)

#### 2.1 rss-collector Skill
- **触发**: Cron 定时任务或手动调用
- **功能**:
  - 读取 USER.md 偏好配置
  - 获取未读文章
  - 智能评分算法
  - 生成摘要和关键词
  - 输出 Markdown 格式日报

#### 2.2 rss-feedback Skill
- **触发**: 用户反馈指令
- **功能**:
  - 收集用户喜欢/不喜欢反馈
  - 记录到 SOUL.md
  - 周期性优化偏好权重

#### 2.3 Cron Jobs
- **rss-daily**: 每日 8:00 生成日报
- **rss-feedback**: 每周日 4:00 优化偏好

### 3. 配置层 (config/)

用户主要修改的目录，包含模板文件：

| 文件 | 作用 | 必需 |
|------|------|------|
| USER.md | 阅读偏好、兴趣领域、权重 | ✅ |
| channels.yml | 推送渠道配置 | ✅ |
| feeds.opml | RSS 订阅源列表 | ❌ |

### 4. 推送渠道

支持多种推送方式：
- Telegram
- Discord
- Slack
- 企业微信
- 邮件

---

## 数据流

### 日常流程（日报生成）

```
1. Cron 触发 rss-daily skill
   │
2. Skill 读取 config/USER.md（用户偏好）
   │
3. 调用 MCP Server 获取未读文章
   │
4. 评分算法筛选文章
   │
5. 调用 MCP fetch_full_content 获取全文
   │
6. AI 生成摘要和关键词
   │
7. 生成 Markdown 日报
   │
8. 推送到配置的渠道
   │
9. 标记已读
```

### 配置流程（首次部署）

```
1. 复制模板仓库
   │
2. make init（检查依赖、生成配置模板）
   │
3. 配置 WeWeChat（如需微信公众号）
   │
4. 导入订阅源到 Miniflux
   │
5. 编辑 USER.md 设置偏好
   │
6. 编辑 channels.yml 设置推送
   │
7. make up 启动服务
   │
8. make test 验证
   │
9. make enable-cron 启用定时任务
```

---

## 配置结构

### USER.md 模板结构

```markdown
# 用户阅读偏好配置

## 兴趣领域（权重 1-10）

| 领域 | 权重 | 关键词 |
|------|------|--------|
| AI/LLM | 10 | LLM, transformer, GPT, Claude |
| 系统架构 | 8 | distributed, microservices |
| ... | ... | ... |

## 信源分级

### Tier 1（高优先级，1.5x 权重）
- Source A
- Source B

### Tier 2（标准优先级，1.0x 权重）
- Source C
- Source D

## 内容过滤器

### 自动排除
- 加密货币/NFT
- 政治新闻
- ...

### 自动降级
- 纯新闻无分析（-5分）
- 产品广告（-5分）
- ...
```

### channels.yml 模板结构

```yaml
channels:
  telegram:
    enabled: true
    bot_token: "${TELEGRAM_BOT_TOKEN}"
    chat_id: "${TELEGRAM_CHAT_ID}"

  discord:
    enabled: false
    webhook_url: "${DISCORD_WEBHOOK_URL}"

  slack:
    enabled: false
    webhook_url: "${SLACK_WEBHOOK_URL}"

  # 其他渠道...
```

---

## 文件结构

```
rss-daily-suite/
├── .github/
│   └── TEMPLATE.md              # GitHub Template 说明
├── infrastructure/
│   ├── docker-compose.yml       # Miniflux + PostgreSQL
│   ├── docker-compose.rsshub.yml
│   ├── docker-compose.wewechat.yml
│   ├── mcp-server/
│   │   ├── src/
│   │   │   ├── index.ts
│   │   │   ├── miniflux-client.ts
│   │   │   └── tools.ts
│   │   ├── package.json
│   │   ├── tsconfig.json
│   │   └── README.md
│   └── setup.sh                 # 初始化脚本
├── openclaw/
│   ├── skills/
│   │   ├── rss-collector/
│   │   │   └── SKILL.md
│   │   └── rss-feedback/
│   │       └── SKILL.md
│   └── cron/
│       ├── rss-daily.yml
│       └── rss-feedback.yml
├── config/
│   ├── USER.md.template
│   ├── channels.yml.template
│   └── feeds.opml.template
├── scripts/
│   ├── import-wechat-feeds.sh
│   └── health-check.sh
├── docs/
│   ├── 01-quick-start.md
│   ├── 02-customization.md
│   ├── 03-wechat-setup.md
│   └── 04-architecture.md
├── Makefile
└── README.md
```

---

## Makefile 命令

| 命令 | 作用 |
|------|------|
| `make init` | 初始化：检查依赖、生成配置 |
| `make up` | 启动所有服务 |
| `make down` | 停止所有服务 |
| `make setup-wechat` | 配置 WeWeChat |
| `make import-feeds` | 导入订阅源到 Miniflux |
| `make test` | 验证系统连通性 |
| `make enable-cron` | 启用定时任务 |
| `make logs` | 查看服务日志 |
| `make backup` | 备份数据 |

---

## 依赖关系

### 运行时依赖

```yaml
必需:
  - Docker
  - Docker Compose
  - OpenClaw CLI

可选:
  - Node.js (开发 MCP server 时需要)
```

### 服务依赖

```
Miniflux 依赖: PostgreSQL
MCP Server 依赖: Miniflux
OpenClaw Skills 依赖: MCP Server
WeWeChat: 独立运行，与 Miniflux 通过 RSS 协议交互
```

---

## 安全考虑

1. **API Token**: Miniflux API Token 存储在环境变量，不提交到 Git
2. **推送渠道凭证**: 使用环境变量或 .env 文件
3. **数据持久化**: PostgreSQL 数据使用 Docker volume，提供备份脚本
4. **网络隔离**: Docker Compose 使用内部网络，不暴露不必要端口

---

## 扩展性设计

1. **新推送渠道**: 在 channels.yml 添加配置，在 skill 中添加对应逻辑
2. **新内容源**: 只需添加到 Miniflux，无需修改代码
3. **新评分算法**: 修改 rss-collector skill 的评分逻辑
4. **自定义输出格式**: 修改 skill 的模板生成部分

---

## 部署检查清单

- [ ] Docker 和 Docker Compose 已安装
- [ ] OpenClaw CLI 已安装并配置
- [ ] 已创建 GitHub 仓库（从模板）
- [ ] 已运行 `make init`
- [ ] 已配置 `config/USER.md`
- [ ] 已配置 `config/channels.yml`
- [ ] 已启动服务 (`make up`)
- [ ] 已验证服务健康 (`make test`)
- [ ] 已导入 RSS 订阅源
- [ ] 已启用定时任务 (`make enable-cron`)

---

## 设计决策记录

### 决策 1: Template Repo vs CLI Tool
- **选择**: Template Repo
- **理由**: 更易于理解和定制，无需维护 CLI 包

### 决策 2: 分层配置 vs 单文件配置
- **选择**: 分层配置（USER.md + channels.yml + feeds.opml）
- **理由**: 职责分离，降低认知负担

### 决策 3: MCP Server 内置 vs 独立
- **选择**: 内置在 infrastructure/
- **理由**: 方便版本管理，避免外部依赖

### 决策 4: WeWeChat 可选依赖
- **选择**: 作为可选 docker-compose 文件
- **理由**: 不是所有用户都需要微信公众号

---

*设计文档版本: 1.0*
*创建日期: 2026-03-01*
*状态: 已批准，待实现*
