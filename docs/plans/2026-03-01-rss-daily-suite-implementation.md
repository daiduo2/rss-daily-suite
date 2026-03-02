# RSS Daily Suite 实现计划

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 创建可复用的 RSS 日报系统模板仓库，使团队成员能够快速部署自己的个性化日报。

**Architecture:** 分层解耦设计 - infrastructure/ 包含 Docker 服务和 MCP Server，openclaw/ 包含 Skills 和 Cron 任务，config/ 包含用户可配置的文件。

**Tech Stack:** Docker, Docker Compose, TypeScript (MCP Server), OpenClaw, Miniflux, PostgreSQL, WeWeChat (optional), RSSHub (optional)

---

## 任务清单总览

### Phase 1: 基础目录结构和基础设施
- [ ] Task 1: 创建仓库根目录结构和配置文件
- [ ] Task 2: 创建 Miniflux Docker Compose 配置
- [ ] Task 3: 创建 WeWeChat Docker Compose 配置
- [ ] Task 4: 创建 RSSHub Docker Compose 配置
- [ ] Task 5: 创建 MCP Server 基础代码

### Phase 2: OpenClaw 配置
- [ ] Task 6: 创建 rss-collector Skill
- [ ] Task 7: 创建 rss-feedback Skill
- [ ] Task 8: 创建 Cron 任务配置

### Phase 3: 用户配置模板
- [ ] Task 9: 创建 USER.md 模板
- [ ] Task 10: 创建 channels.yml 模板
- [ ] Task 11: 创建 feeds.opml 模板

### Phase 4: 辅助脚本和工具
- [ ] Task 12: 创建 setup.sh 初始化脚本
- [ ] Task 13: 创建 health-check.sh 健康检查脚本
- [ ] Task 14: 创建 import-wechat-feeds.sh 脚本
- [ ] Task 15: 创建 Makefile

### Phase 5: 文档
- [ ] Task 16: 创建主 README.md
- [ ] Task 17: 创建 01-quick-start.md
- [ ] Task 18: 创建 02-customization.md
- [ ] Task 19: 创建 03-wechat-setup.md
- [ ] Task 20: 创建 04-architecture.md

---

## Phase 1: 基础目录结构和基础设施

### Task 1: 创建仓库根目录结构和配置文件

**Files:**
- Create: `.gitignore`
- Create: `.github/TEMPLATE.md`
- Create: `infrastructure/.env.example`

**Step 1: 创建 .gitignore**

```bash
cat > .gitignore << 'EOF'
# Environment variables
.env
.env.local

# Node.js
node_modules/
dist/
*.log
npm-debug.log*

# Docker
.docker/

# Data volumes
data/
volumes/

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# User config (generated from templates)
config/USER.md
config/channels.yml
config/feeds.opml

# Reports
reports/
EOF
```

**Step 2: 验证文件创建**

```bash
cat .gitignore
```
Expected: 显示完整的 .gitignore 内容

**Step 3: 创建 .github/TEMPLATE.md**

```bash
mkdir -p .github
cat > .github/TEMPLATE.md << 'EOF'
# GitHub Template Instructions

This is a template repository for RSS Daily Suite.

## Quick Setup

1. Click "Use this template" to create your own repository
2. Clone your new repository
3. Run `make init` to initialize
4. Follow the setup wizard

## Documentation

- [Quick Start](docs/01-quick-start.md)
- [Customization](docs/02-customization.md)
- [WeChat Setup](docs/03-wechat-setup.md)
- [Architecture](docs/04-architecture.md)

## Support

For issues and feature requests, please open an issue in your repository.
EOF
```

**Step 4: 创建 infrastructure/.env.example**

```bash
mkdir -p infrastructure
cat > infrastructure/.env.example << 'EOF'
# Miniflux Configuration
MINIFLUX_URL=http://localhost:8080
MINIFLUX_API_TOKEN=your_miniflux_api_token_here
MINIFLUX_ADMIN_USERNAME=admin
MINIFLUX_ADMIN_PASSWORD=admin123

# Database Configuration
POSTGRES_USER=miniflux
POSTGRES_PASSWORD=miniflux_secret_password

# MCP Server Configuration
MCP_SERVER_NAME=miniflux-mcp-server
MCP_SERVER_VERSION=1.0.0

# WeWeChat Configuration (Optional)
WEWECHAT_ENABLED=false
WEWECHAT_PORT=8081

# RSSHub Configuration (Optional)
RSSHub_ENABLED=false
RSSHub_PORT=1200

# Channel Configurations (Optional)
TELEGRAM_BOT_TOKEN=
TELEGRAM_CHAT_ID=
DISCORD_WEBHOOK_URL=
SLACK_WEBHOOK_URL=
EOF
```

**Step 5: 提交**

```bash
git add .gitignore .github/TEMPLATE.md infrastructure/.env.example
git commit -m "feat: add repository structure and base configuration files"
```

---

### Task 2: 创建 Miniflux Docker Compose 配置

**Files:**
- Create: `infrastructure/docker-compose.yml`
- Create: `infrastructure/docker-compose.sqlite.yml`

**Step 1: 创建主 Docker Compose 文件**

```bash
cat > infrastructure/docker-compose.yml << 'EOF'
version: '3.8'

services:
  miniflux:
    image: miniflux/miniflux:latest
    container_name: rss-miniflux
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      - DATABASE_URL=postgres://${POSTGRES_USER:-miniflux}:${POSTGRES_PASSWORD:-miniflux}@db/miniflux?sslmode=disable
      - RUN_MIGRATIONS=1
      - CREATE_ADMIN=1
      - ADMIN_USERNAME=${MINIFLUX_ADMIN_USERNAME:-admin}
      - ADMIN_PASSWORD=${MINIFLUX_ADMIN_PASSWORD:-admin123}
      - POLLING_FREQUENCY=30
      - BATCH_SIZE=100
    depends_on:
      db:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "/usr/bin/miniflux", "-healthcheck", "auto"]
      interval: 30s
      timeout: 10s
      retries: 3
    networks:
      - rss-network

  db:
    image: postgres:15-alpine
    container_name: rss-postgres
    restart: unless-stopped
    environment:
      - POSTGRES_USER=${POSTGRES_USER:-miniflux}
      - POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-miniflux}
      - POSTGRES_DB=miniflux
    volumes:
      - miniflux-db:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD", "pg_isready", "-U", "${POSTGRES_USER:-miniflux}"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:
      - rss-network

volumes:
  miniflux-db:

networks:
  rss-network:
    driver: bridge
EOF
```

**Step 2: 创建 SQLite 版本（开发用）**

```bash
cat > infrastructure/docker-compose.sqlite.yml << 'EOF'
version: '3.8'

services:
  miniflux:
    image: miniflux/miniflux:latest
    container_name: rss-miniflux
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      - DATABASE_URL=sqlite:/data/miniflux.db
      - RUN_MIGRATIONS=1
      - CREATE_ADMIN=1
      - ADMIN_USERNAME=${MINIFLUX_ADMIN_USERNAME:-admin}
      - ADMIN_PASSWORD=${MINIFLUX_ADMIN_PASSWORD:-admin123}
    volumes:
      - miniflux-data:/data
    healthcheck:
      test: ["CMD", "/usr/bin/miniflux", "-healthcheck", "auto"]
      interval: 30s
      timeout: 10s
      retries: 3

volumes:
  miniflux-data:
EOF
```

**Step 3: 验证配置**

```bash
cd infrastructure && docker-compose config > /dev/null && echo "Config valid" || echo "Config invalid"
```
Expected: "Config valid"

**Step 4: 提交**

```bash
git add infrastructure/docker-compose.yml infrastructure/docker-compose.sqlite.yml
git commit -m "feat: add Miniflux Docker Compose configurations"
```

---

### Task 3: 创建 WeWeChat Docker Compose 配置

**Files:**
- Create: `infrastructure/docker-compose.wewechat.yml`

**Step 1: 创建 WeWeChat Docker Compose**

```bash
cat > infrastructure/docker-compose.wewechat.yml << 'EOF'
version: '3.8'

services:
  wewechat:
    image: cnbills/wechat-rss:latest
    container_name: rss-wewechat
    restart: unless-stopped
    ports:
      - "${WEWECHAT_PORT:-8081}:8080"
    environment:
      - NODE_ENV=production
      - PORT=8080
    volumes:
      - wewechat-data:/app/data
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3
    networks:
      - rss-network

volumes:
  wewechat-data:

networks:
  rss-network:
    external: true
    name: infrastructure_rss-network
EOF
```

**Step 2: 提交**

```bash
git add infrastructure/docker-compose.wewechat.yml
git commit -m "feat: add WeWeChat Docker Compose configuration"
```

---

### Task 4: 创建 RSSHub Docker Compose 配置

**Files:**
- Create: `infrastructure/docker-compose.rsshub.yml`

**Step 1: 创建 RSSHub Docker Compose**

```bash
cat > infrastructure/docker-compose.rsshub.yml << 'EOF'
version: '3.8'

services:
  rsshub:
    image: diygod/rsshub:latest
    container_name: rss-rsshub
    restart: unless-stopped
    ports:
      - "${RSSHub_PORT:-1200}:1200"
    environment:
      - NODE_ENV=production
      - CACHE_TYPE=memory
      - PUPPETEER_WS_ENDPOINT=
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:1200"]
      interval: 30s
      timeout: 10s
      retries: 3
    networks:
      - rss-network

networks:
  rss-network:
    external: true
    name: infrastructure_rss-network
EOF
```

**Step 2: 提交**

```bash
git add infrastructure/docker-compose.rsshub.yml
git commit -m "feat: add RSSHub Docker Compose configuration"
```

---

### Task 5: 创建 MCP Server 基础代码

**Files:**
- Create: `infrastructure/mcp-server/package.json`
- Create: `infrastructure/mcp-server/tsconfig.json`
- Create: `infrastructure/mcp-server/src/index.ts`
- Create: `infrastructure/mcp-server/src/miniflux-client.ts`
- Create: `infrastructure/mcp-server/src/tools.ts`
- Create: `infrastructure/mcp-server/.env.example`
- Create: `infrastructure/mcp-server/README.md`

**Step 1: 创建 package.json**

```bash
mkdir -p infrastructure/mcp-server/src

cat > infrastructure/mcp-server/package.json << 'EOF'
{
  "name": "miniflux-mcp-server",
  "version": "1.0.0",
  "description": "MCP Server for Miniflux RSS Reader",
  "type": "module",
  "main": "dist/index.js",
  "scripts": {
    "build": "tsc",
    "dev": "tsc --watch",
    "start": "node dist/index.js",
    "typecheck": "tsc --noEmit"
  },
  "dependencies": {
    "@modelcontextprotocol/sdk": "^1.0.0",
    "dotenv": "^16.4.0",
    "zod": "^3.22.0"
  },
  "devDependencies": {
    "@types/node": "^20.0.0",
    "typescript": "^5.3.0"
  },
  "engines": {
    "node": ">=18.0.0"
  }
}
EOF
```

**Step 2: 创建 tsconfig.json**

```bash
cat > infrastructure/mcp-server/tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "Node16",
    "moduleResolution": "Node16",
    "outDir": "./dist",
    "rootDir": "./src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "declaration": true,
    "declarationMap": true,
    "sourceMap": true
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules", "dist"]
}
EOF
```

**Step 3: 创建 src/index.ts**

```bash
cat > infrastructure/mcp-server/src/index.ts << 'EOF'
/**
 * MCP Server Entry Point
 * Miniflux RSS Reader Integration
 */

import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
  Tool,
} from "@modelcontextprotocol/sdk/types.js";
import dotenv from "dotenv";
import { MinifluxClient } from "./miniflux-client.js";
import { tools } from "./tools.js";

dotenv.config();

const MINIFLUX_URL = process.env.MINIFLUX_URL || "http://localhost:8080";
const MINIFLUX_API_TOKEN = process.env.MINIFLUX_API_TOKEN || "";
const SERVER_NAME = process.env.MCP_SERVER_NAME || "miniflux-mcp-server";
const SERVER_VERSION = process.env.MCP_SERVER_VERSION || "1.0.0";

if (!MINIFLUX_API_TOKEN) {
  console.error("Error: MINIFLUX_API_TOKEN is required");
  process.exit(1);
}

const minifluxClient = new MinifluxClient({
  baseUrl: MINIFLUX_URL,
  apiToken: MINIFLUX_API_TOKEN,
});

const server = new Server(
  {
    name: SERVER_NAME,
    version: SERVER_VERSION,
  },
  {
    capabilities: {
      tools: {},
    },
  }
);

server.setRequestHandler(ListToolsRequestSchema, async () => {
  const mcpTools: Tool[] = tools.map((tool) => ({
    name: tool.name,
    description: tool.description,
    inputSchema: {
      type: "object",
      properties: tool.parameters.shape as Record<string, any>,
    },
  }));

  return { tools: mcpTools };
});

server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: args } = request.params;

  const tool = tools.find((t) => t.name === name);
  if (!tool) {
    throw new Error(`Unknown tool: ${name}`);
  }

  try {
    const validatedArgs = tool.parameters.parse(args);
    const result = await tool.handler(minifluxClient, validatedArgs);

    return {
      content: [
        {
          type: "text",
          text: JSON.stringify(result, null, 2),
        },
      ],
    };
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    return {
      content: [
        {
          type: "text",
          text: `Error: ${errorMessage}`,
        },
      ],
      isError: true,
    };
  }
});

async function main() {
  const transport = new StdioServerTransport();
  await server.connect(transport);
  console.error(`MCP Server "${SERVER_NAME}" v${SERVER_VERSION} running on stdio`);
}

main().catch((error) => {
  console.error("Fatal error:", error);
  process.exit(1);
});
EOF
```

**Step 4: 创建 src/miniflux-client.ts**

```bash
cat > infrastructure/mcp-server/src/miniflux-client.ts << 'EOF'
/**
 * Miniflux API Client
 */

import { z } from "zod";

const EntrySchema = z.object({
  id: z.number(),
  user_id: z.number(),
  feed_id: z.number(),
  status: z.enum(["unread", "read", "removed"]),
  hash: z.string(),
  title: z.string(),
  url: z.string().url(),
  comments_url: z.string().url().optional(),
  published_at: z.string().datetime(),
  created_at: z.string().datetime(),
  content: z.string().optional(),
  author: z.string().optional(),
  share_code: z.string().optional().default(""),
  starred: z.boolean().optional().default(false),
  reading_time: z.number(),
  enclosures: z.array(z.any()).optional(),
  feed: z.object({
    id: z.number(),
    user_id: z.number(),
    category: z.object({
      id: z.number(),
      user_id: z.number(),
      title: z.string(),
    }),
    title: z.string(),
    site_url: z.string().url(),
    feed_url: z.string().url(),
  }).optional(),
  tags: z.array(z.any()).optional(),
});

export type Entry = z.infer<typeof EntrySchema>;

const FeedSchema = z.object({
  id: z.number(),
  user_id: z.number(),
  category: z.object({
    id: z.number(),
    user_id: z.number(),
    title: z.string(),
  }),
  title: z.string(),
  site_url: z.string().url(),
  feed_url: z.string().url(),
  checked_at: z.string().datetime(),
  next_check_at: z.string().datetime().optional(),
  parsing_error_count: z.number().optional().default(0),
  parsing_error_message: z.string().optional(),
  disabled: z.boolean().optional().default(false),
});

export type Feed = z.infer<typeof FeedSchema>;

export interface MinifluxConfig {
  baseUrl: string;
  apiToken: string;
}

export class MinifluxClient {
  private config: MinifluxConfig;

  constructor(config: MinifluxConfig) {
    this.config = config;
  }

  private async request<T>(
    endpoint: string,
    options: RequestInit = {}
  ): Promise<T> {
    const url = `${this.config.baseUrl}/v1${endpoint}`;
    const response = await fetch(url, {
      ...options,
      headers: {
        "X-Auth-Token": this.config.apiToken,
        "Content-Type": "application/json",
        ...options.headers,
      },
    });

    if (!response.ok) {
      const error = await response.text();
      throw new Error(`Miniflux API error: ${response.status} ${error}`);
    }

    if (response.status === 204) {
      return undefined as T;
    }

    return response.json() as Promise<T>;
  }

  async getUnreadEntries(params?: {
    limit?: number;
    offset?: number;
    feed_id?: number;
    category_id?: number;
  }): Promise<{ total: number; entries: Entry[] }> {
    const searchParams = new URLSearchParams();
    if (params?.limit) searchParams.append("limit", String(params.limit));
    if (params?.offset) searchParams.append("offset", String(params.offset));
    if (params?.feed_id) searchParams.append("feed_id", String(params.feed_id));
    if (params?.category_id) searchParams.append("category_id", String(params.category_id));
    searchParams.append("status", "unread");

    const query = searchParams.toString();
    const result = await this.request<{ total: number; entries: unknown[] }>(`/entries?${query}`);

    return {
      total: result.total,
      entries: result.entries.map(e => EntrySchema.parse(e)),
    };
  }

  async getEntry(entryId: number): Promise<Entry> {
    const result = await this.request<unknown>(`/entries/${entryId}`);
    return EntrySchema.parse(result);
  }

  async fetchFullContent(entryId: number): Promise<{ content: string; entry?: Entry }> {
    const result = await this.request<{ content: string; entry?: unknown }>(
      `/entries/${entryId}/fetch-content`,
      { method: "GET" }
    );

    return {
      content: result.content,
      entry: result.entry ? EntrySchema.parse(result.entry) : undefined,
    };
  }

  async markAsRead(entryId: number): Promise<void> {
    await this.request(`/entries`, {
      method: "PUT",
      body: JSON.stringify({
        entry_ids: [entryId],
        status: "read",
      }),
    });
  }

  async markMultipleAsRead(entryIds: number[]): Promise<void> {
    await this.request(`/entries`, {
      method: "PUT",
      body: JSON.stringify({
        entry_ids: entryIds,
        status: "read",
      }),
    });
  }

  async getFeeds(): Promise<Feed[]> {
    const result = await this.request<unknown[]>(`/feeds`);
    return result.map(f => FeedSchema.parse(f));
  }

  async searchEntries(query: string, limit: number = 20): Promise<{ total: number; entries: Entry[] }> {
    const searchParams = new URLSearchParams();
    searchParams.append("search", query);
    searchParams.append("limit", String(limit));

    const result = await this.request<{ total: number; entries: unknown[] }>(`/entries?${searchParams.toString()}`);

    return {
      total: result.total,
      entries: result.entries.map(e => EntrySchema.parse(e)),
    };
  }

  async getMe(): Promise<{ id: number; username: string; language: string; theme: string }> {
    return this.request(`/me`);
  }
}
EOF
```

**Step 5: 创建 src/tools.ts**

```bash
cat > infrastructure/mcp-server/src/tools.ts << 'EOF'
/**
 * MCP Tools Definition
 */

import { z } from "zod";
import { MinifluxClient } from "./miniflux-client.js";

export interface Tool {
  name: string;
  description: string;
  parameters: z.ZodObject<any>;
  handler: (client: MinifluxClient, args: any) => Promise<any>;
}

export const tools: Tool[] = [
  {
    name: "get_unread_entries",
    description: "获取未读文章列表",
    parameters: z.object({
      limit: z.number().optional().describe("返回数量限制，默认20"),
      feed_id: z.number().optional().describe("筛选特定订阅源"),
      category_id: z.number().optional().describe("筛选特定分类"),
    }),
    handler: async (client, args) => {
      const result = await client.getUnreadEntries({
        limit: args.limit || 20,
        feed_id: args.feed_id,
        category_id: args.category_id,
      });
      return {
        total: result.total,
        entries: result.entries.map(e => ({
          id: e.id,
          title: e.title,
          url: e.url,
          author: e.author,
          published_at: e.published_at,
          reading_time: e.reading_time,
          feed_title: e.feed?.title,
        })),
      };
    },
  },

  {
    name: "get_entry",
    description: "获取单篇文章详情",
    parameters: z.object({
      entry_id: z.number().describe("文章ID"),
    }),
    handler: async (client, args) => {
      const entry = await client.getEntry(args.entry_id);
      return {
        id: entry.id,
        title: entry.title,
        url: entry.url,
        author: entry.author,
        published_at: entry.published_at,
        content: entry.content,
        reading_time: entry.reading_time,
        feed_title: entry.feed?.title,
        tags: entry.tags,
      };
    },
  },

  {
    name: "fetch_full_content",
    description: "抓取文章全文内容",
    parameters: z.object({
      entry_id: z.number().describe("文章ID"),
    }),
    handler: async (client, args) => {
      const result = await client.fetchFullContent(args.entry_id);
      return {
        content: result.content,
        title: result.entry?.title,
        url: result.entry?.url,
      };
    },
  },

  {
    name: "mark_as_read",
    description: "标记文章为已读",
    parameters: z.object({
      entry_id: z.number().describe("文章ID"),
    }),
    handler: async (client, args) => {
      await client.markAsRead(args.entry_id);
      return { success: true, message: "已标记为已读" };
    },
  },

  {
    name: "mark_multiple_as_read",
    description: "批量标记文章为已读",
    parameters: z.object({
      entry_ids: z.array(z.number()).describe("文章ID列表"),
    }),
    handler: async (client, args) => {
      await client.markMultipleAsRead(args.entry_ids);
      return { success: true, message: `已标记 ${args.entry_ids.length} 篇文章为已读` };
    },
  },

  {
    name: "get_feeds",
    description: "获取所有订阅源列表",
    parameters: z.object({}),
    handler: async (client) => {
      const feeds = await client.getFeeds();
      return {
        total: feeds.length,
        feeds: feeds.map(f => ({
          id: f.id,
          title: f.title,
          site_url: f.site_url,
          feed_url: f.feed_url,
          category: f.category.title,
          checked_at: f.checked_at,
        })),
      };
    },
  },

  {
    name: "search_entries",
    description: "搜索文章",
    parameters: z.object({
      query: z.string().describe("搜索关键词"),
      limit: z.number().optional().describe("返回数量限制，默认20"),
    }),
    handler: async (client, args) => {
      const result = await client.searchEntries(args.query, args.limit || 20);
      return {
        total: result.total,
        entries: result.entries.map(e => ({
          id: e.id,
          title: e.title,
          url: e.url,
          author: e.author,
          published_at: e.published_at,
          reading_time: e.reading_time,
          feed_title: e.feed?.title,
        })),
      };
    },
  },

  {
    name: "get_user_info",
    description: "获取当前用户信息",
    parameters: z.object({}),
    handler: async (client) => {
      return await client.getMe();
    },
  },
];
EOF
```

**Step 6: 创建 .env.example 和 README**

```bash
cat > infrastructure/mcp-server/.env.example << 'EOF'
# Miniflux API Configuration
MINIFLUX_URL=http://localhost:8080
MINIFLUX_API_TOKEN=your_api_token_here

# Server Configuration
MCP_SERVER_NAME=miniflux-mcp-server
MCP_SERVER_VERSION=1.0.0
EOF

cat > infrastructure/mcp-server/README.md << 'EOF'
# Miniflux MCP Server

Model Context Protocol server for Miniflux RSS reader.

## Installation

```bash
npm install
npm run build
```

## Configuration

Copy `.env.example` to `.env` and fill in your Miniflux API token.

## Available Tools

- `get_unread_entries` - Get list of unread articles
- `get_entry` - Get single article details
- `fetch_full_content` - Fetch full article content
- `mark_as_read` - Mark article as read
- `mark_multiple_as_read` - Mark multiple articles as read
- `get_feeds` - Get all subscribed feeds
- `search_entries` - Search articles
- `get_user_info` - Get current user info

## Usage

This server communicates via stdio. Configure it in your MCP client:

```json
{
  "mcpServers": {
    "miniflux": {
      "command": "node",
      "args": ["/path/to/rss-daily-suite/infrastructure/mcp-server/dist/index.js"],
      "env": {
        "MINIFLUX_URL": "http://localhost:8080",
        "MINIFLUX_API_TOKEN": "your_token"
      }
    }
  }
}
```
EOF
```

**Step 7: 提交**

```bash
git add infrastructure/mcp-server/
git commit -m "feat: add MCP server implementation"
```

---

## Phase 2: OpenClaw 配置

### Task 6: 创建 rss-collector Skill

**Files:**
- Create: `openclaw/skills/rss-collector/SKILL.md`

**Step 1: 创建 Skill 定义**

```bash
mkdir -p openclaw/skills/rss-collector

cat > openclaw/skills/rss-collector/SKILL.md << 'EOF'
# Skill: rss-collector

## Description

Intelligent RSS collection and AI-powered daily digest generation.
Reads user preferences from USER.md, fetches unread articles, scores them,
and generates a personalized daily report.

## Invocation

### By Cron

```yaml
# cron/rss-daily.yml
name: rss-daily
schedule: "0 8 * * *"  # Daily at 8:00 AM
isolated: true
```

### By User

- "Run rss daily" - Generate today's digest
- "Fetch RSS" - Get latest articles

## Workflow

### Phase 0: Load Preferences

Read `config/USER.md` to understand:
- Interest domains with weights (1-10)
- Source tiers (Tier 1 / Tier 2)
- Content filters (include/exclude keywords)
- Output preferences

### Phase 1: Fetch Articles

Use MCP tool `get_unread_entries` to fetch unread articles (default: 40).

### Phase 2: Score Articles

```
Total Score = Base Score (0-100)
            + Domain Match (+10 × weight)
            + Source Tier Bonus (Tier 1: +50%, Tier 2: +0%)
            + Keyword Match (+5 per keyword)
            - Filter Penalty (-50 if excluded)
```

### Phase 3: Select & Fetch Content

Select top 6-8 articles by score.
Use `fetch_full_content` to get full text for each selected article.

### Phase 4: Generate Summaries

For each selected article:
- Generate 300-word Chinese summary
- Extract 3-5 keywords
- Determine importance level (Must-read / Recommended / Good-to-know)
- Write personalized recommendation reason

### Phase 5: Generate Report

Create Markdown report:
- Title: RSS Daily - YYYY-MM-DD
- Executive Summary (2-3 sentences)
- User Preference Match Overview
- Featured Articles (6-8)
- Topic Distribution
- Today's Insights
- Feedback Invitation

### Phase 6: Save Report

Save to `~/Documents/RSS-Daily/YYYY-MM-DD.md`

### Phase 7: Mark as Read

Use `mark_multiple_as_read` to mark selected articles as read.

### Phase 8: Push Notification

Send report to configured channels (if enabled).

## Dependencies

- MCP Server: miniflux
- Files: config/USER.md
- Output: ~/Documents/RSS-Daily/

## Configuration

User preferences are defined in `config/USER.md`:

```markdown
## 兴趣领域（权重 1-10）
| 领域 | 权重 | 关键词 |
|------|------|--------|
| AI/LLM | 10 | LLM, transformer |

## 信源分级
### Tier 1（1.5x 权重）
- Source A
- Source B
```
EOF
```

**Step 2: 提交**

```bash
git add openclaw/skills/rss-collector/
git commit -m "feat: add rss-collector skill definition"
```

---

### Task 7: 创建 rss-feedback Skill

**Files:**
- Create: `openclaw/skills/rss-feedback/SKILL.md`

**Step 1: 创建 Skill 定义**

```bash
mkdir -p openclaw/skills/rss-feedback

cat > openclaw/skills/rss-feedback/SKILL.md << 'EOF'
# Skill: rss-feedback

## Description

Collect user feedback on RSS articles and automatically optimize reading preferences.

## Invocation

### By User

- "喜欢 [article title]" - Mark article as liked
- "不喜欢 [article title]" - Mark article as not interested
- "RSS 反馈" - View weekly feedback statistics

### By Cron

```yaml
# cron/rss-feedback.yml
name: rss-feedback
schedule: "0 4 * * 0"  # Weekly on Sunday at 4:00 AM
isolated: true
```

## Workflow

### Collect Feedback

When user says "喜欢 XXX":
1. Search article by title using `search_entries`
2. Record feedback to SOUL.md:
   ```markdown
   ## RSS Feedback Log

   ### 2026-03-01
   - ✅ [Article Title] (Source) - Liked
   - ❌ [Article Title] (Source) - Disliked
   ```
3. Update reading statistics

### Weekly Optimization (Cron)

Every Sunday at 4:00 AM:
1. Read feedback log from SOUL.md
2. Analyze patterns:
   - Domains with consistent likes → increase weight (+1)
   - Domains with consistent dislikes → decrease weight (-1)
   - Sources with >70% like rate → upgrade to Tier 1
   - Sources with <30% like rate → downgrade or remove
3. Update USER.md with new weights
4. Generate weekly feedback report

## Feedback Format

```markdown
## RSS Feedback - Week of 2026-02-24

### Statistics
- Total liked: 15
- Total disliked: 3
- Like rate: 83%

### Top Domains
| Domain | Count | Avg Score |
|--------|-------|-----------|
| AI/LLM | 8 | 9.2 |
| System Design | 4 | 8.5 |

### Preference Adjustments
- AI/LLM: 10 → 10 (max)
- System Design: 8 → 9
- Basic Tutorials: 5 → 3

### Source Changes
- Upgraded to Tier 1: PaperAgent
- Downgraded to Tier 2: TechNewsDaily
```

## Dependencies

- MCP Server: miniflux
- Files: SOUL.md, USER.md
EOF
```

**Step 2: 提交**

```bash
git add openclaw/skills/rss-feedback/
git commit -m "feat: add rss-feedback skill definition"
```

---

### Task 8: 创建 Cron 任务配置

**Files:**
- Create: `openclaw/cron/rss-daily.yml`
- Create: `openclaw/cron/rss-feedback.yml`

**Step 1: 创建日报 Cron**

```bash
mkdir -p openclaw/cron

cat > openclaw/cron/rss-daily.yml << 'EOF'
name: rss-daily
description: 每日RSS日报生成
schedule: "0 8 * * *"  # 每天上午8:00
isolated: true
working_directory: "~/.openclaw"
tasks:
  - name: generate-daily-digest
    description: |
      生成个性化RSS日报：
      1. 读取 USER.md 了解用户偏好
      2. 获取40篇未读文章
      3. 使用评分算法筛选top文章
      4. 抓取全文并生成摘要
      5. 输出Markdown日报
      6. 标记已读并推送
EOF
```

**Step 2: 创建反馈 Cron**

```bash
cat > openclaw/cron/rss-feedback.yml << 'EOF'
name: rss-feedback
description: 每周RSS偏好优化
schedule: "0 4 * * 0"  # 每周日凌晨4:00
isolated: true
working_directory: "~/.openclaw"
tasks:
  - name: optimize-preferences
    description: |
      优化阅读偏好：
      1. 读取过去一周的反馈记录
      2. 分析喜好评分
      3. 调整领域权重
      4. 优化信源分级
      5. 生成优化报告
EOF
```

**Step 3: 提交**

```bash
git add openclaw/cron/
git commit -m "feat: add cron job configurations"
```

---

## Phase 3: 用户配置模板

### Task 9: 创建 USER.md 模板

**Files:**
- Create: `config/USER.md.template`

**Step 1: 创建模板**

```bash
mkdir -p config

cat > config/USER.md.template << 'EOF'
# 用户阅读偏好配置

> 复制此文件为 USER.md 并根据你的兴趣进行修改

## 兴趣领域（权重 1-10）

| 领域 | 权重 | 关键词 |
|------|------|--------|
| AI/LLM 技术 | 10 | LLM, transformer, GPT, Claude, 大模型 |
| AI 工程 | 9 | MLOps, RAG, fine-tuning, agent |
| 系统架构 | 8 | distributed, microservices, cloud native |
| 开发工具 | 7 | CLI, automation, developer experience |
| 编程语言 | 6 | TypeScript, Python, Rust, Go |
| 科技行业 | 5 | startup, product, tech trends |

## 信源分级

### Tier 1（高优先级，1.5x 权重）

这些来源的内容质量高，优先推荐：

- Andrej Karpathy 博客
- PaperAgent
- MIT Technology Review
- 美团技术团队

### Tier 2（标准优先级，1.0x 权重）

常规推荐的来源：

- 36氪
- 量子位
- The GitHub Blog
- Hacker News

## 内容过滤器

### 自动排除（-100分）

以下内容不会出现：

- 加密货币 / NFT / Web3 炒作
- 政治新闻
- 娱乐八卦
- 未经证实的传闻

### 自动降级（-5分）

这些内容会降低优先级：

- 纯新闻无深度分析
- 产品广告 / 软文
- 入门级教程
- 重复的行业八卦

## 输出偏好

- 语言：中文
- 摘要长度：300字
- 每日文章数：6-8篇
- 推送时间：早上 8:00

## 反馈历史（自动更新）

<!-- 此部分由 rss-feedback skill 自动维护 -->

EOF
```

**Step 2: 提交**

```bash
git add config/USER.md.template
git commit -m "feat: add USER.md template"
```

---

### Task 10: 创建 channels.yml 模板

**Files:**
- Create: `config/channels.yml.template`

**Step 1: 创建模板**

```bash
cat > config/channels.yml.template << 'EOF'
# 推送渠道配置
# 复制此文件为 channels.yml 并填写你的配置

channels:
  # Telegram 推送
  telegram:
    enabled: false
    bot_token: "${TELEGRAM_BOT_TOKEN}"
    chat_id: "${TELEGRAM_CHAT_ID}"
    format: markdown

  # Discord 推送
  discord:
    enabled: false
    webhook_url: "${DISCORD_WEBHOOK_URL}"
    username: "RSS Daily"
    format: markdown

  # Slack 推送
  slack:
    enabled: false
    webhook_url: "${SLACK_WEBHOOK_URL}"
    username: "RSS Daily"
    icon_emoji: ":newspaper:"
    format: markdown

  # 企业微信推送
  wecom:
    enabled: false
    webhook_url: "${WECOM_WEBHOOK_URL}"
    format: text

  # 邮件推送（需配置 SMTP）
  email:
    enabled: false
    smtp_host: "${SMTP_HOST}"
    smtp_port: "${SMTP_PORT}"
    smtp_user: "${SMTP_USER}"
    smtp_pass: "${SMTP_PASS}"
    to: "${EMAIL_TO}"
    format: html

# 推送行为配置
delivery:
  # 推送时间（覆盖 cron 时间）
  time: "08:00"

  # 批量推送还是单条推送
  batch: true

  # 失败重试次数
  retries: 3

  # 超时时间（秒）
  timeout: 30
EOF
```

**Step 2: 提交**

```bash
git add config/channels.yml.template
git commit -m "feat: add channels.yml template"
```

---

### Task 11: 创建 feeds.opml 模板

**Files:**
- Create: `config/feeds.opml.template`

**Step 1: 创建模板**

```bash
cat > config/feeds.opml.template << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<opml version="2.0">
  <head>
    <title>My RSS Feeds</title>
  </head>
  <body>
    <!-- 技术博客 -->
    <outline text="技术博客" title="技术博客">
      <outline type="rss" text="美团技术团队" title="美团技术团队"
        xmlUrl="https://tech.meituan.com/feed/" />
      <outline type="rss" text="酷壳" title="酷壳"
        xmlUrl="https://coolshell.cn/feed" />
    </outline>

    <!-- AI/ML -->
    <outline text="AI/ML" title="AI/ML">
      <outline type="rss" text="PaperAgent" title="PaperAgent"
        xmlUrl="https://rsshub.app/wechat/mpwxsearch/PaperAgent" />
      <outline type="rss" text="量子位" title="量子位"
        xmlUrl="https://rsshub.app/wechat/mpwxsearch/量子位" />
    </outline>

    <!-- 科技媒体 -->
    <outline text="科技媒体" title="科技媒体">
      <outline type="rss" text="36氪" title="36氪"
        xmlUrl="https://rsshub.app/36kr/news/latest" />
    </outline>

    <!-- 开发者 -->
    <outline text="开发者" title="开发者">
      <outline type="rss" text="GitHub Blog" title="GitHub Blog"
        xmlUrl="https://github.blog/feed/" />
    </outline>

    <!-- 自定义订阅 -->
    <outline text="我的订阅" title="我的订阅">
      <!-- 添加你的订阅源 -->
    </outline>
  </body>
</opml>
EOF
```

**Step 2: 提交**

```bash
git add config/feeds.opml.template
git commit -m "feat: add feeds.opml template"
```

---

## Phase 4: 辅助脚本和工具

### Task 12: 创建 setup.sh 初始化脚本

**Files:**
- Create: `infrastructure/setup.sh`

**Step 1: 创建初始化脚本**

```bash
cat > infrastructure/setup.sh << 'EOF'
#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== RSS Daily Suite 初始化 ===${NC}"
echo ""

# 检查依赖
echo -e "${YELLOW}检查依赖...${NC}"

if ! command -v docker &> /dev/null; then
    echo -e "${RED}错误: Docker 未安装${NC}"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}错误: Docker Compose 未安装${NC}"
    exit 1
fi

if ! command -v openclaw &> /dev/null; then
    echo -e "${YELLOW}警告: OpenClaw CLI 未安装${NC}"
    echo "请访问 https://openclaw.dev 安装"
fi

echo -e "${GREEN}✓ 依赖检查通过${NC}"
echo ""

# 创建配置文件
echo -e "${YELLOW}创建配置文件...${NC}"

if [ ! -f "$SCRIPT_DIR/.env" ]; then
    cp "$SCRIPT_DIR/.env.example" "$SCRIPT_DIR/.env"
    echo -e "${GREEN}✓ 创建 infrastructure/.env${NC}"
    echo -e "${YELLOW}  请编辑 infrastructure/.env 设置你的配置${NC}"
else
    echo -e "${YELLOW}  infrastructure/.env 已存在，跳过${NC}"
fi

cd "$PROJECT_DIR"

if [ ! -f "config/USER.md" ]; then
    cp config/USER.md.template config/USER.md
    echo -e "${GREEN}✓ 创建 config/USER.md${NC}"
    echo -e "${YELLOW}  请编辑 config/USER.md 设置你的阅读偏好${NC}"
else
    echo -e "${YELLOW}  config/USER.md 已存在，跳过${NC}"
fi

if [ ! -f "config/channels.yml" ]; then
    cp config/channels.yml.template config/channels.yml
    echo -e "${GREEN}✓ 创建 config/channels.yml${NC}"
    echo -e "${YELLOW}  请编辑 config/channels.yml 设置推送渠道${NC}"
else
    echo -e "${YELLOW}  config/channels.yml 已存在，跳过${NC}"
fi

if [ ! -f "config/feeds.opml" ]; then
    cp config/feeds.opml.template config/feeds.opml
    echo -e "${GREEN}✓ 创建 config/feeds.opml${NC}"
    echo -e "${YELLOW}  请编辑 config/feeds.opml 添加你的RSS订阅${NC}"
else
    echo -e "${YELLOW}  config/feeds.opml 已存在，跳过${NC}"
fi

echo ""

# 创建必要的目录
echo -e "${YELLOW}创建数据目录...${NC}"
mkdir -p ~/Documents/RSS-Daily
mkdir -p "$PROJECT_DIR/reports"
echo -e "${GREEN}✓ 目录创建完成${NC}"
echo ""

# 安装 MCP Server 依赖
echo -e "${YELLOW}安装 MCP Server 依赖...${NC}"
cd "$SCRIPT_DIR/mcp-server"
if [ ! -d "node_modules" ]; then
    npm install
    echo -e "${GREEN}✓ 依赖安装完成${NC}"
else
    echo -e "${YELLOW}  依赖已安装，跳过${NC}"
fi

# 构建 MCP Server
echo -e "${YELLOW}构建 MCP Server...${NC}"
npm run build
echo -e "${GREEN}✓ MCP Server 构建完成${NC}"

echo ""
echo -e "${GREEN}=== 初始化完成 ===${NC}"
echo ""
echo "下一步:"
echo "  1. 编辑 infrastructure/.env 设置 Miniflux API Token"
echo "  2. 编辑 config/USER.md 设置阅读偏好"
echo "  3. 编辑 config/channels.yml 设置推送渠道"
echo "  4. 运行 'make up' 启动服务"
echo ""
EOF

chmod +x infrastructure/setup.sh
```

**Step 2: 测试脚本语法**

```bash
bash -n infrastructure/setup.sh && echo "Script syntax OK"
```
Expected: "Script syntax OK"

**Step 3: 提交**

```bash
git add infrastructure/setup.sh
git commit -m "feat: add setup.sh initialization script"
```

---

### Task 13: 创建 health-check.sh 脚本

**Files:**
- Create: `scripts/health-check.sh`

**Step 1: 创建脚本**

```bash
mkdir -p scripts

cat > scripts/health-check.sh << 'EOF'
#!/bin/bash

# RSS Daily Suite 健康检查脚本

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== RSS Daily Suite 健康检查 ===${NC}"
echo ""

EXIT_CODE=0

# 检查 Docker 服务
echo -e "${YELLOW}检查 Docker 服务...${NC}"

if docker ps | grep -q "rss-miniflux"; then
    echo -e "${GREEN}✓ Miniflux 运行中${NC}"
else
    echo -e "${RED}✗ Miniflux 未运行${NC}"
    EXIT_CODE=1
fi

if docker ps | grep -q "rss-postgres"; then
    echo -e "${GREEN}✓ PostgreSQL 运行中${NC}"
else
    echo -e "${RED}✗ PostgreSQL 未运行${NC}"
    EXIT_CODE=1
fi

echo ""

# 检查 Miniflux API
echo -e "${YELLOW}检查 Miniflux API...${NC}"

MINIFLUX_URL="${MINIFLUX_URL:-http://localhost:8080}"
MINIFLUX_API_TOKEN="${MINIFLUX_API_TOKEN:-}"

if [ -z "$MINIFLUX_API_TOKEN" ]; then
    echo -e "${YELLOW}! MINIFLUX_API_TOKEN 未设置${NC}"
    EXIT_CODE=1
else
    if curl -s -o /dev/null -w "%{http_code}" \
        -H "X-Auth-Token: $MINIFLUX_API_TOKEN" \
        "${MINIFLUX_URL}/v1/me" | grep -q "200"; then
        echo -e "${GREEN}✓ Miniflux API 响应正常${NC}"
    else
        echo -e "${RED}✗ Miniflux API 无法访问${NC}"
        EXIT_CODE=1
    fi
fi

echo ""

# 检查 MCP Server
echo -e "${YELLOW}检查 MCP Server...${NC}"

MCP_SERVER_PATH="infrastructure/mcp-server/dist/index.js"
if [ -f "$MCP_SERVER_PATH" ]; then
    echo -e "${GREEN}✓ MCP Server 已构建${NC}"
else
    echo -e "${RED}✗ MCP Server 未构建${NC}"
    echo "  运行: cd infrastructure/mcp-server && npm run build"
    EXIT_CODE=1
fi

echo ""

# 检查配置文件
echo -e "${YELLOW}检查配置文件...${NC}"

if [ -f "config/USER.md" ]; then
    echo -e "${GREEN}✓ config/USER.md 存在${NC}"
else
    echo -e "${RED}✗ config/USER.md 不存在${NC}"
    EXIT_CODE=1
fi

if [ -f "config/channels.yml" ]; then
    echo -e "${GREEN}✓ config/channels.yml 存在${NC}"
else
    echo -e "${YELLOW}! config/channels.yml 不存在（推送功能将不可用）${NC}"
fi

echo ""

# 检查输出目录
echo -e "${YELLOW}检查输出目录...${NC}"

if [ -d "~/Documents/RSS-Daily" ]; then
    echo -e "${GREEN}✓ 输出目录存在${NC}"
else
    echo -e "${YELLOW}! 输出目录不存在，将自动创建${NC}"
fi

echo ""

if [ $EXIT_CODE -eq 0 ]; then
    echo -e "${GREEN}=== 所有检查通过 ===${NC}"
else
    echo -e "${RED}=== 部分检查失败，请查看上方日志 ===${NC}"
fi

exit $EXIT_CODE
EOF

chmod +x scripts/health-check.sh
```

**Step 2: 提交**

```bash
git add scripts/health-check.sh
git commit -m "feat: add health check script"
```

---

### Task 14: 创建 import-wechat-feeds.sh 脚本

**Files:**
- Create: `scripts/import-wechat-feeds.sh`

**Step 1: 创建脚本**

```bash
cat > scripts/import-wechat-feeds.sh << 'EOF'
#!/bin/bash

# 导入微信公众号 RSS 到 Miniflux

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== 导入微信公众号订阅 ===${NC}"
echo ""

MINIFLUX_URL="${MINIFLUX_URL:-http://localhost:8080}"
MINIFLUX_API_TOKEN="${MINIFLUX_API_TOKEN:-}"
WEWECHAT_URL="${WEWECHAT_URL:-http://localhost:8081}"

if [ -z "$MINIFLUX_API_TOKEN" ]; then
    echo -e "${RED}错误: MINIFLUX_API_TOKEN 未设置${NC}"
    exit 1
fi

# 检查 WeWeChat
echo -e "${YELLOW}检查 WeWeChat 服务...${NC}"
if ! curl -s "${WEWECHAT_URL}/health" > /dev/null 2>&1; then
    echo -e "${RED}错误: WeWeChat 服务未运行${NC}"
    echo "请先运行: make up-wechat"
    exit 1
fi
echo -e "${GREEN}✓ WeWeChat 运行中${NC}"
echo ""

# 示例：添加公众号
# 实际使用时需要从 WeWeChat 获取 RSS URL
echo -e "${YELLOW}请按以下步骤添加微信公众号:${NC}"
echo ""
echo "1. 访问 WeWeChat 网页: ${WEWECHAT_URL}"
echo "2. 搜索你想订阅的公众号"
echo "3. 复制 RSS 链接"
echo "4. 在 Miniflux 中添加订阅:"
echo "   curl -X POST \"${MINIFLUX_URL}/v1/feeds\" \\"
echo "     -H \"X-Auth-Token: ${MINIFLUX_API_TOKEN}\" \\"
echo "     -H \"Content-Type: application/json\" \\"
echo "     -d '{\"feed_url\":\"RSS_URL\",\"category_id\":1}'"
echo ""
echo -e "${GREEN}或使用 Miniflux Web 界面手动添加${NC}"

# 可选：从配置文件批量导入
if [ -f "config/wechat-feeds.txt" ]; then
    echo ""
    echo -e "${YELLOW}从 config/wechat-feeds.txt 批量导入...${NC}"
    while IFS= read -r line; do
        if [ -n "$line" ] && [[ ! "$line" =~ ^# ]]; then
            feed_name=$(echo "$line" | cut -d'|' -f1)
            feed_url=$(echo "$line" | cut -d'|' -f2)

            echo "添加: $feed_name"
            curl -s -X POST "${MINIFLUX_URL}/v1/feeds" \
                -H "X-Auth-Token: ${MINIFLUX_API_TOKEN}" \
                -H "Content-Type: application/json" \
                -d "{\"feed_url\":\"${feed_url}\",\"category_id\":1}" > /dev/null || true
        fi
    done < config/wechat-feeds.txt
    echo -e "${GREEN}✓ 批量导入完成${NC}"
fi

echo ""
echo -e "${GREEN}=== 完成 ===${NC}"
EOF

chmod +x scripts/import-wechat-feeds.sh
```

**Step 2: 提交**

```bash
git add scripts/import-wechat-feeds.sh
git commit -m "feat: add wechat feeds import script"
```

---

### Task 15: 创建 Makefile

**Files:**
- Create: `Makefile`

**Step 1: 创建 Makefile**

```bash
cat > Makefile << 'EOF'
# RSS Daily Suite Makefile

.PHONY: help init up down setup-wechat import-feeds test enable-cron logs backup

# 默认目标
help:
	@echo "RSS Daily Suite - 可用命令:"
	@echo ""
	@echo "  make init           - 初始化项目（检查依赖、生成配置）"
	@echo "  make up             - 启动所有服务"
	@echo "  make down           - 停止所有服务"
	@echo "  make setup-wechat   - 配置 WeWeChat（微信公众号）"
	@echo "  make import-feeds   - 导入订阅源到 Miniflux"
	@echo "  make test           - 运行健康检查"
	@echo "  make enable-cron    - 启用定时任务"
	@echo "  make logs           - 查看服务日志"
	@echo "  make backup         - 备份数据"
	@echo ""

# 初始化
init:
	@echo "正在初始化..."
	@cd infrastructure && ./setup.sh

# 启动服务
up:
	@echo "启动 Miniflux..."
	@cd infrastructure && docker-compose up -d
	@echo "服务已启动，访问 http://localhost:8080"

# 停止服务
down:
	@echo "停止服务..."
	@cd infrastructure && docker-compose down

# 启动 WeWeChat
up-wechat:
	@echo "启动 WeWeChat..."
	@cd infrastructure && docker-compose -f docker-compose.wewechat.yml up -d
	@echo "WeWeChat 已启动，访问 http://localhost:8081"

# 启动 RSSHub
up-rsshub:
	@echo "启动 RSSHub..."
	@cd infrastructure && docker-compose -f docker-compose.rsshub.yml up -d
	@echo "RSSHub 已启动，访问 http://localhost:1200"

# 配置 WeWeChat
setup-wechat: up-wechat
	@echo "WeWeChat 配置:"
	@echo "1. 访问 http://localhost:8081"
	@echo "2. 按界面提示扫码登录微信"
	@echo "3. 搜索公众号并获取 RSS 链接"
	@echo "4. 将 RSS 链接添加到 Miniflux"

# 导入订阅源
import-feeds:
	@echo "导入订阅源..."
	@./scripts/import-wechat-feeds.sh

# 健康检查
test:
	@echo "运行健康检查..."
	@./scripts/health-check.sh

# 启用定时任务
enable-cron:
	@echo "启用 OpenClaw 定时任务..."
	@echo "请将 openclaw/cron/*.yml 复制到 ~/.openclaw/cron/"
	@echo "然后运行: openclaw cron enable"

# 查看日志
logs:
	@cd infrastructure && docker-compose logs -f

# 备份数据
backup:
	@echo "备份数据..."
	@mkdir -p backups
	@docker exec rss-postgres pg_dump -U miniflux miniflux > backups/miniflux-$$(date +%Y%m%d-%H%M%S).sql
	@echo "备份完成: backups/"

# 构建 MCP Server
build-mcp:
	@echo "构建 MCP Server..."
	@cd infrastructure/mcp-server && npm run build
	@echo "构建完成"

# 清理
clean:
	@echo "清理容器和数据..."
	@cd infrastructure && docker-compose down -v
	@echo "已清理"
EOF
```

**Step 2: 提交**

```bash
git add Makefile
git commit -m "feat: add Makefile with common commands"
```

---

## Phase 5: 文档

### Task 16: 创建主 README.md

**Files:**
- Create: `README.md`

**Step 1: 创建 README**

```bash
cat > README.md << 'EOF'
# RSS Daily Suite

个性化 RSS 日报系统模板。基于 OpenClaw + Miniflux + MCP，支持微信公众号，智能文章筛选，自动生成中文摘要。

## 特性

- 🤖 **AI 驱动** - 智能评分算法，个性化文章推荐
- 📱 **微信公众号** - 集成 WeWeChat，获取公众号文章
- 🔄 **自进化** - 根据反馈自动优化阅读偏好
- 📤 **多渠道推送** - Telegram、Discord、Slack、企业微信
- 🐳 **Docker 部署** - 一键启动，简单维护
- 📝 **中文摘要** - 自动生成 300 字中文摘要

## 架构

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│  WeWeChat    │────▶│   Miniflux   │────▶│  MCP Server  │
│ (微信公众号) │     │  (RSS Reader)│     │  (API Bridge)│
└──────────────┘     └──────────────┘     └──────────────┘
                                                     │
                                              OpenClaw Skills
                                               (rss-collector)
                                                     │
                                              Daily Report
                                                     │
                                            ┌──────────────┐
                                            │   推送渠道   │
                                            └──────────────┘
```

## 快速开始

### 1. 使用模板创建仓库

点击 "Use this template" 创建你的仓库，然后克隆：

```bash
git clone <your-repo-url>
cd rss-daily-suite
```

### 2. 初始化

```bash
make init
```

这会：
- 检查 Docker、OpenClaw 等依赖
- 创建配置文件（从模板复制）
- 安装并构建 MCP Server

### 3. 配置

编辑生成的配置文件：

```bash
# 1. 基础设施配置
vim infrastructure/.env

# 2. 阅读偏好
vim config/USER.md

# 3. 推送渠道（可选）
vim config/channels.yml
```

### 4. 启动服务

```bash
make up
```

访问 http://localhost:8080 配置 Miniflux。

### 5. 添加订阅源

- 常规 RSS：直接在 Miniflux 添加
- 微信公众号：先运行 `make setup-wechat`，然后导入

### 6. 测试

```bash
make test
```

### 7. 启用自动日报

```bash
make enable-cron
```

## 目录结构

```
rss-daily-suite/
├── infrastructure/          # Docker 服务和 MCP Server
│   ├── docker-compose.yml   # Miniflux + PostgreSQL
│   ├── docker-compose.wewechat.yml
│   ├── docker-compose.rsshub.yml
│   ├── mcp-server/          # MCP Server 代码
│   └── setup.sh             # 初始化脚本
├── openclaw/               # OpenClaw 配置
│   ├── skills/              # Skill 定义
│   └── cron/                # 定时任务
├── config/                 # 用户配置（需编辑）
│   ├── USER.md              # 阅读偏好
│   ├── channels.yml         # 推送渠道
│   └── feeds.opml           # 订阅源列表
├── scripts/                # 辅助脚本
├── docs/                   # 详细文档
└── Makefile               # 常用命令
```

## 常用命令

| 命令 | 说明 |
|------|------|
| `make init` | 初始化项目 |
| `make up` | 启动服务 |
| `make down` | 停止服务 |
| `make setup-wechat` | 配置微信公众号 |
| `make test` | 健康检查 |
| `make logs` | 查看日志 |
| `make backup` | 备份数据 |

## 详细文档

- [01-快速开始](docs/01-quick-start.md)
- [02-个性化配置](docs/02-customization.md)
- [03-微信公众号配置](docs/03-wechat-setup.md)
- [04-系统架构](docs/04-architecture.md)

## 依赖

- Docker & Docker Compose
- OpenClaw CLI
- Node.js 18+（构建 MCP Server）

## 贡献

这是一个模板仓库，欢迎 Fork 并根据自己的需求定制。

## License

MIT
EOF
```

**Step 2: 提交**

```bash
git add README.md
git commit -m "docs: add main README"
```

---

### Task 17-20: 创建详细文档

由于篇幅限制，这里列出文档框架，实际实现时再填充详细内容：

**Task 17: 01-quick-start.md**
- 5 分钟快速部署指南
- 常见问题排查

**Task 18: 02-customization.md**
- USER.md 配置详解
- 评分算法说明
- 自定义推送渠道

**Task 19: 03-wechat-setup.md**
- WeWeChat 部署
- 扫码登录流程
- 获取 RSS 链接

**Task 20: 04-architecture.md**
- 系统组件详解
- 数据流说明
- 扩展指南

---

## 计划完成

**计划已保存到:** `docs/plans/2026-03-01-rss-daily-suite-implementation.md`

**两个执行选项:**

**1. Subagent-Driven（当前会话）** - 我为每个任务分派新鲜子代理，任务间审查，快速迭代

**2. Parallel Session（单独会话）** - 在新会话中打开，批量执行带检查点

**推荐选择？** Phase 1-2（基础设施和 OpenClaw 配置）建议用 Subagent-Driven，Phase 3-5（模板、脚本、文档）可以并行处理。
