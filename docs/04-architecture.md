# 系统架构详解

本文档详细介绍 RSS Daily Suite 的系统架构、组件交互和数据流。

## 目录

1. [系统概览](#系统概览)
2. [组件详解](#组件详解)
3. [数据流](#数据流)
4. [配置管理](#配置管理)
5. [扩展系统](#扩展系统)
6. [安全考虑](#安全考虑)

## 系统概览

### 整体架构

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           RSS Daily Suite                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        Data Layer                                    │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐              │   │
│  │  │  PostgreSQL  │  │  Miniflux    │  │  WeWeChat    │              │   │
│  │  │  (Database)  │  │  (RSS Store) │  │ (WeChat RSS) │              │   │
│  │  └──────────────┘  └──────┬───────┘  └──────┬───────┘              │   │
│  │                           │                 │                      │   │
│  └───────────────────────────┼─────────────────┼──────────────────────┘   │
│                              │                 │                          │
│                              ▼                 ▼                          │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                      API Layer (MCP Server)                          │   │
│  │  ┌──────────────────────────────────────────────────────────────┐   │   │
│  │  │  Miniflux MCP Server                                         │   │   │
│  │  │  ├── get_unread_entries()                                    │   │   │
│  │  │  ├── get_entry()                                             │   │   │
│  │  │  ├── fetch_full_content()                                    │   │   │
│  │  │  ├── mark_as_read()                                          │   │   │
│  │  │  ├── mark_multiple_as_read()                                 │   │   │
│  │  │  ├── get_feeds()                                             │   │   │
│  │  │  ├── search_entries()                                        │   │   │
│  │  │  └── get_user_info()                                         │   │   │
│  │  └──────────────────────────────────────────────────────────────┘   │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                              │                                            │
│                              ▼                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                   Processing Layer (OpenClaw)                        │   │
│  │  ┌───────────────────┐        ┌───────────────────┐                │   │
│  │  │  rss-collector    │        │  rss-feedback     │                │   │
│  │  │  (Skill)          │        │  (Skill)          │                │   │
│  │  │                   │        │                   │                │   │
│  │  │  1. Load prefs    │        │  1. Collect       │                │   │
│  │  │  2. Fetch articles│        │     feedback      │                │   │
│  │  │  3. Score content │        │  2. Analyze       │                │   │
│  │  │  4. Summarize     │        │     patterns      │                │   │
│  │  │  5. Generate      │        │  3. Optimize      │                │   │
│  │  │     report        │        │     weights       │                │   │
│  │  │  6. Push          │        │  4. Update        │                │   │
│  │  │     notification  │        │     USER.md       │                │   │
│  │  └───────────────────┘        └───────────────────┘                │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                              │                                            │
│                              ▼                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                      Output Layer                                    │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐              │   │
│  │  │  ~/Documents │  │  Telegram    │  │  Discord     │              │   │
│  │  │  /RSS-Daily  │  │  (Bot API)   │  │  (Webhook)   │              │   │
│  │  │  (Markdown)  │  │              │  │              │              │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘              │   │
│  │                                                                     │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐              │   │
│  │  │  Slack       │  │  Email       │  │  WeCom       │              │   │
│  │  │  (Webhook)   │  │  (SMTP)      │  │  (Webhook)   │              │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘              │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

## 组件详解

### Miniflux

**角色**: RSS 阅读器和数据存储

**功能**:
- 订阅管理（添加、删除、分类 RSS 源）
- 文章抓取和存储
- 阅读状态管理（已读/未读）
- 全文搜索
- API 接口

**技术栈**:
- Go 语言编写
- PostgreSQL 数据库
- RESTful API

**配置**:
```yaml
# docker-compose.yml
services:
  miniflux:
    image: miniflux/miniflux:latest
    environment:
      - DATABASE_URL=postgres://user:pass@db/miniflux
      - POLLING_FREQUENCY=30  # 每30分钟抓取一次
```

**API 端点**:
- `GET /v1/feeds` - 获取所有订阅
- `GET /v1/entries` - 获取文章列表
- `PUT /v1/entries/{id}` - 更新文章（标记已读）
- `GET /v1/entries?status=unread` - 获取未读文章

### MCP Server

**角色**: Model Context Protocol 服务器，连接 Miniflux 和 OpenClaw

**功能**:
- 提供标准化的工具接口
- 封装 Miniflux API 调用
- 内容抓取和解析

**技术栈**:
- TypeScript/Node.js
- MCP SDK
- Miniflux Client

**核心工具**:

```typescript
// 获取未读文章
interface GetUnreadEntries {
  limit?: number;      // 默认 40
  offset?: number;     // 分页偏移
}

// 获取单篇文章
interface GetEntry {
  entry_id: number;    // 文章 ID
}

// 抓取全文
interface FetchFullContent {
  url: string;         // 文章 URL
}

// 标记已读
interface MarkAsRead {
  entry_id: number;
}

// 批量标记已读
interface MarkMultipleAsRead {
  entry_ids: number[];
}

// 搜索文章
interface SearchEntries {
  query: string;
  limit?: number;
}

// 获取所有订阅
interface GetFeeds {
}

// 获取用户信息
interface GetUserInfo {
}
```

**配置示例**:
```json
{
  "mcpServers": {
    "miniflux": {
      "command": "node",
      "args": ["/path/to/mcp-server/dist/index.js"],
      "env": {
        "MINIFLUX_URL": "http://localhost:8080",
        "MINIFLUX_API_TOKEN": "your_token"
      }
    }
  }
}
```

### OpenClaw Skills

#### rss-collector

**角色**: 日报生成器

**触发方式**:
- Cron: 每天 8:00 (`0 8 * * *`)
- 手动: "生成 RSS 日报"

**工作流程**:

```
┌─────────────────────────────────────────────────────────────┐
│                    rss-collector Workflow                    │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  Phase 0: Load Preferences                                   │
│  ├── Read config/USER.md                                     │
│  ├── Parse interest domains (权重 1-10)                      │
│  ├── Parse source tiers (Tier 1/2)                           │
│  └── Parse content filters                                   │
│                          │                                   │
│                          ▼                                   │
│  Phase 1: Fetch Articles                                     │
│  ├── Call MCP: get_unread_entries(limit=40)                  │
│  └── Return article list                                     │
│                          │                                   │
│                          ▼                                   │
│  Phase 2: Score Articles                                     │
│  ├── For each article:                                       │
│  │   ├── Base Score (0-100)                                  │
│  │   ├── + Domain Match (10 × weight)                        │
│  │   ├── × Source Tier (1.5x or 1.0x)                        │
│  │   ├── + Keyword Match (5 × count)                         │
│  │   └── - Filter Penalty (-100 or -5)                       │
│  └── Sort by total score                                     │
│                          │                                   │
│                          ▼                                   │
│  Phase 3: Select & Fetch                                     │
│  ├── Select top 6-8 articles                                 │
│  ├── For each selected:                                      │
│  │   └── Call MCP: fetch_full_content(url)                   │
│  └── Store full text                                         │
│                          │                                   │
│                          ▼                                   │
│  Phase 4: Generate Summaries                                 │
│  ├── For each article:                                       │
│  │   ├── Generate 300-word Chinese summary                   │
│  │   ├── Extract 3-5 keywords                                │
│  │   ├── Determine importance (Must/Rec/Good)                │
│  │   └── Write recommendation reason                         │
│  └── Collect summaries                                       │
│                          │                                   │
│                          ▼                                   │
│  Phase 5: Generate Report                                    │
│  ├── Create Markdown structure:                              │
│  │   ├── Title: RSS Daily - YYYY-MM-DD                       │
│  │   ├── Executive Summary (2-3 sentences)                   │
│  │   ├── Preference Match Overview                           │
│  │   ├── Featured Articles (6-8)                             │
│  │   ├── Topic Distribution                                   │
│  │   ├── Today's Insights                                     │
│  │   └── Feedback Invitation                                  │
│  └── Render to string                                        │
│                          │                                   │
│                          ▼                                   │
│  Phase 6: Save Report                                        │
│  └── Write to ~/Documents/RSS-Daily/YYYY-MM-DD.md            │
│                          │                                   │
│                          ▼                                   │
│  Phase 7: Mark as Read                                       │
│  └── Call MCP: mark_multiple_as_read(ids)                    │
│                          │                                   │
│                          ▼                                   │
│  Phase 8: Push Notification                                  │
│  ├── Read config/channels.yml                                │
│  ├── For each enabled channel:                               │
│  │   ├── Format message                                      │
│  │   └── Send via channel API                                │
│  └── Log results                                             │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

#### rss-feedback

**角色**: 偏好优化器

**触发方式**:
- Cron: 每周日凌晨 4:00 (`0 4 * * 0`)
- 手动: "喜欢 XXX" / "不喜欢 XXX"

**工作流程**:

```
┌─────────────────────────────────────────────────────────────┐
│                   rss-feedback Workflow                      │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  User Feedback Collection                                    │
│  ├── User says: "喜欢 [article]"                             │
│  ├── Search article via MCP                                  │
│  ├── Record to SOUL.md:                                      │
│  │   ├── Article title, source, topics                       │
│  │   ├── Feedback type (like/dislike)                       │
│  │   └── Timestamp                                          │
│  └── Update statistics                                       │
│                          │                                   │
│                          ▼                                   │
│  Weekly Optimization (Cron)                                  │
│  ├── Read feedback log from SOUL.md                          │
│  ├── Analyze patterns:                                       │
│  │   ├── High-rated domains                                 │
│  │   ├── High-rated topics                                  │
│  │   ├── Low-rated content types                            │
│  │   └── Time-based preferences                             │
│  ├── Generate recommendations:                               │
│  │   ├── Adjust domain weights                               │
│  │   ├── Upgrade/downgrade sources                          │
│  │   └── Update filters                                     │
│  ├── Update USER.md                                          │
│  └── Generate weekly report                                  │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### WeWeChat

**角色**: 微信公众号 RSS 转换器

**功能**:
- 微信桌面客户端协议实现
- 公众号文章监控
- RSS feed 生成

**技术栈**:
- 基于微信桌面版协议
- Web 界面（扫码登录）
- RSS 输出

**API**:
- `GET /` - Web 界面（二维码）
- `GET /health` - 健康检查
- `GET /feed/mpwx_{name}` - RSS feed

## 数据流

### 日常数据流

```
Day N, 08:00
│
├─► Cron triggers rss-collector
│   │
│   ├─► Read USER.md (preferences)
│   │
│   ├─► MCP: get_unread_entries(40)
│   │   │
│   │   └─► Miniflux API: SELECT * FROM entries WHERE status='unread'
│   │
│   ├─► Score articles
│   │   │
│   │   ├─► Match domains
│   │   ├─► Apply tier bonus
│   │   ├─► Count keywords
│   │   └─► Apply filters
│   │
│   ├─► Select top 6-8
│   │
│   ├─► MCP: fetch_full_content(url) for each
│   │   │
│   │   └─► HTTP GET article URL
│   │       └─► Parse HTML → Extract content
│   │
│   ├─► Generate summaries (AI)
│   │
│   ├─► Generate Markdown report
│   │
│   ├─► Save to ~/Documents/RSS-Daily/YYYY-MM-DD.md
│   │
│   ├─► MCP: mark_multiple_as_read(ids)
│   │   │
│   │   └─► Miniflux API: UPDATE entries SET status='read'
│   │
│   └─► Push to channels
│       │
│       ├─► Telegram Bot API
│       ├─► Discord Webhook
│       ├─► Slack Webhook
│       └─► Email SMTP
│
└─► Done

Day N, User reads article
│
├─► User: "喜欢这篇文章"
│
└─► rss-feedback records to SOUL.md

Day N+7, 04:00 (Sunday)
│
├─► Cron triggers rss-feedback
│   │
│   ├─► Read SOUL.md (feedback history)
│   │
│   ├─► Analyze patterns
│   │
│   ├─► Update USER.md weights
│   │
│   └─► Generate optimization report
│
└─► Done
```

### 配置数据流

```
User edits config/USER.md
│
├─► Save file
│
├─► Next rss-collector run
│   │
│   └─► Read new preferences
│       └─► Apply to scoring
│
└─► Preferences updated

User edits config/channels.yml
│
├─► Save file
│
├─► Next push operation
│   │
│   └─► Read new channel config
│       └─► Push to new channels
│
└─► Channels updated
```

## 配置管理

### 配置文件层级

```
┌─────────────────────────────────────────────────────────────┐
│                    Configuration Layers                      │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  Layer 1: System Defaults                                    │
│  ├── Embedded in code                                        │
│  ├── Example: default scoring weights                        │
│  └── Least priority                                          │
│                          │                                   │
│                          ▼                                   │
│  Layer 2: Template Files                                     │
│  ├── config/*.template                                       │
│  ├── USER.md.template                                        │
│  ├── channels.yml.template                                   │
│  └── feeds.opml.template                                     │
│                          │                                   │
│                          ▼                                   │
│  Layer 3: User Configuration                                 │
│  ├── config/USER.md                                          │
│  ├── config/channels.yml                                     │
│  ├── config/feeds.opml                                       │
│  └── infrastructure/.env                                     │
│  └── Highest priority                                        │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 配置加载顺序

```
Application Start
│
├─► Load .env
│   └─► Environment variables
│
├─► Load USER.md
│   └─► Parse markdown tables
│       ├─► Interest domains
│       ├─► Source tiers
│       └─► Content filters
│
├─► Load channels.yml
│   └─► Parse YAML
│       ├─► Channel configs
│       └─► Delivery settings
│
└─► Ready
```

### 配置热重载

某些配置支持热重载（无需重启）：

| 配置文件 | 热重载 | 说明 |
|----------|--------|------|
| USER.md | 是 | 每次 skill 运行时读取 |
| channels.yml | 是 | 每次推送时读取 |
| feeds.opml | 否 | 需要重新导入 |
| .env | 否 | 需要重启服务 |

## 扩展系统

### 添加新的推送渠道

1. 创建渠道处理器：

```typescript
// infrastructure/mcp-server/src/channels/new-channel.ts
export class NewChannel {
  async send(message: string, config: Config): Promise<void> {
    // Implementation
  }
}
```

2. 注册到配置：

```yaml
# config/channels.yml
channels:
  new-channel:
    enabled: true
    api_key: "${NEW_CHANNEL_API_KEY}"
```

3. 更新 skill：

```markdown
# openclaw/skills/rss-collector/SKILL.md
Phase 8: Push Notification
- Send to new-channel
```

### 添加新的 Skill

1. 创建 skill 目录：

```
openclaw/skills/new-skill/
└── SKILL.md
```

2. 编写 skill 定义：

```markdown
# Skill: new-skill

## Description
What this skill does.

## Invocation
- "Do something"

## Workflow
1. Step 1
2. Step 2

## Dependencies
- MCP Server: miniflux
```

3. 添加 cron 任务（可选）：

```yaml
# openclaw/cron/new-skill.yml
name: new-skill
schedule: "0 */6 * * *"
tasks:
  - name: do-something
    description: Do something every 6 hours
```

### 自定义评分算法

修改 `openclaw/skills/rss-collector/SKILL.md` 中的评分部分：

```markdown
### Phase 2: Score Articles (Custom)

```
Total Score = Base Score (0-100)
            + Domain Match (15 × weight)     # 增加权重
            + Source Tier Bonus (Tier 1: 2x)  # 提高加成
            + Keyword Match (10 per keyword) # 增加关键词分
            + Recency Bonus (age < 24h: +20)  # 新增时效分
            - Filter Penalty (-100 if excluded)
            - Read Time (too long: -10)       # 新增阅读时长惩罚
```
```

## 安全考虑

### 数据安全

```
┌─────────────────────────────────────────────────────────────┐
│                      Security Layers                         │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  1. Network Isolation                                        │
│     ├── Docker internal network                              │
│     ├── Only Miniflux exposed (port 8080)                    │
│     └── MCP Server via stdio (no network)                    │
│                                                              │
│  2. Authentication                                           │
│     ├── Miniflux: API Token                                  │
│     ├── PostgreSQL: Password                                 │
│     └── WeWeChat: WeChat login                               │
│                                                              │
│  3. Secrets Management                                       │
│     ├── .env file (gitignored)                               │
│     ├── Environment variables                                │
│     └── No hardcoded secrets                                 │
│                                                              │
│  4. Data Protection                                          │
│     ├── Local storage only                                   │
│     ├── No cloud sync                                        │
│     └── User controls all data                               │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 安全最佳实践

1. **API Token 管理**:
   - 使用强随机字符串
   - 定期轮换
   - 不共享 Token

2. **WeChat 账号**:
   - 使用小号登录 WeWeChat
   - 不暴露 WeWeChat 到公网
   - 定期检查账号状态

3. **Docker 安全**:
   - 使用官方镜像
   - 定期更新
   - 限制容器权限

4. **备份加密**:
   ```bash
   # 加密备份
   gpg --symmetric --cipher-algo AES256 backup.sql
   ```

### 隐私保护

- 所有数据本地存储
- 无第三方数据上传
- AI 摘要通过本地或你控制的 API 完成
- 阅读历史不离开你的设备

## 性能优化

### 数据库优化

```sql
-- 添加索引
CREATE INDEX idx_entries_status ON entries(status);
CREATE INDEX idx_entries_feed_id ON entries(feed_id);
CREATE INDEX idx_entries_published_at ON entries(published_at);
```

### 缓存策略

```
┌─────────────────────────────────────────────────────────────┐
│                      Caching Layers                          │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  L1: MCP Server                                              │
│  ├── Cache feed list (TTL: 1 hour)                           │
│  └── Cache user info (TTL: 24 hours)                         │
│                                                              │
│  L2: Skill Level                                             │
│  ├── Cache parsed USER.md (TTL: 5 minutes)                   │
│  └── Cache scored articles (TTL: 1 run)                      │
│                                                              │
│  L3: Content Fetch                                           │
│  └── Cache full content (TTL: 24 hours)                      │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 资源限制

```yaml
# docker-compose.yml
services:
  miniflux:
    deploy:
      resources:
        limits:
          cpus: '1.0'
          memory: 512M
        reservations:
          cpus: '0.5'
          memory: 256M
```

## 监控和日志

### 日志位置

| 组件 | 日志位置 |
|------|----------|
| Miniflux | `docker logs rss-miniflux` |
| PostgreSQL | `docker logs rss-postgres` |
| MCP Server | stdout (via OpenClaw) |
| OpenClaw | `~/.openclaw/logs/` |

### 健康检查

```bash
# 系统健康检查
make test

# 容器健康检查
docker ps

# API 健康检查
curl http://localhost:8080/health
```

### 指标收集

可以添加 Prometheus 监控：

```yaml
# docker-compose.monitoring.yml
services:
  prometheus:
    image: prom/prometheus
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
  grafana:
    image: grafana/grafana
```

## 故障排查

### 常见问题诊断

```
Problem: No articles in daily report
│
├─► Check 1: Are there unread articles?
│   └─► Miniflux Web UI → Unread
│
├─► Check 2: Is USER.md configured?
│   └─► cat config/USER.md
│
├─► Check 3: Is MCP Server working?
│   └─► make test
│
├─► Check 4: Are feeds updating?
│   └─► docker logs rss-miniflux
│
└─► Check 5: Is OpenClaw running?
    └─► openclaw status
```

### 调试模式

启用详细日志：

```bash
# infrastructure/.env
DEBUG=true
LOG_LEVEL=debug

# Run with verbose output
make up
make logs
```

---

**文档版本**: 1.0
**最后更新**: 2024-01
