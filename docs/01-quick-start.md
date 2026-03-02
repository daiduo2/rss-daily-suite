# 快速开始指南

本文档将帮助你在 10 分钟内启动并运行 RSS Daily Suite。

## 目录

1. [前提条件](#前提条件)
2. [安装步骤](#安装步骤)
3. [首次运行](#首次运行)
4. [验证安装](#验证安装)
5. [常见问题](#常见问题)

## 前提条件

在开始之前，请确保你的系统满足以下要求：

### 必需依赖

| 依赖 | 版本 | 安装指南 |
|------|------|----------|
| Docker | 20.10+ | [Get Docker](https://docs.docker.com/get-docker/) |
| Docker Compose | 2.0+ | [Install Compose](https://docs.docker.com/compose/install/) |

### 可选依赖

| 依赖 | 用途 | 安装指南 |
|------|------|----------|
| OpenClaw CLI | 定时任务自动化 | [openclaw.dev](https://openclaw.dev) |

### 检查依赖

```bash
# 检查 Docker
docker --version
# 应输出: Docker version 20.10.x 或更高

# 检查 Docker Compose
docker-compose --version
# 应输出: Docker Compose version v2.x.x 或更高
```

## 安装步骤

### 步骤 1: 使用 GitHub 模板创建仓库

1. 访问 [RSS Daily Suite 模板仓库](https://github.com/your-org/rss-daily-suite)
2. 点击绿色的 "Use this template" 按钮
3. 选择 "Create a new repository"
4. 填写仓库名称（如 `my-rss-daily`）
5. 选择公开或私有
6. 点击 "Create repository"

### 步骤 2: 克隆仓库

```bash
git clone https://github.com/YOUR_USERNAME/my-rss-daily.git
cd my-rss-daily
```

### 步骤 3: 运行初始化脚本

```bash
make init
```

你会看到类似以下的输出：

```
=== RSS Daily Suite 初始化 ===

检查依赖...
✓ 依赖检查通过

创建配置文件...
✓ 创建 infrastructure/.env
  请编辑 infrastructure/.env 设置你的配置
✓ 创建 config/USER.md
  请编辑 config/USER.md 设置你的阅读偏好
✓ 创建 config/channels.yml
  请编辑 config/channels.yml 设置推送渠道
✓ 创建 config/feeds.opml
  请编辑 config/feeds.opml 添加你的RSS订阅

创建数据目录...
✓ 目录创建完成

安装 MCP Server 依赖...
✓ 依赖安装完成

构建 MCP Server...
✓ MCP Server 构建完成

=== 初始化完成 ===

下一步:
  1. 编辑 infrastructure/.env 设置 Miniflux API Token
  2. 编辑 config/USER.md 设置阅读偏好
  3. 编辑 config/channels.yml 设置推送渠道
  4. 运行 'make up' 启动服务
```

### 步骤 4: 配置环境变量

编辑 `infrastructure/.env` 文件：

```bash
vim infrastructure/.env
```

最少需要修改以下配置：

```env
# Miniflux Configuration
MINIFLUX_URL=http://localhost:8080
MINIFLUX_API_TOKEN=your_secure_random_token_here
MINIFLUX_ADMIN_USERNAME=admin
MINIFLUX_ADMIN_PASSWORD=your_secure_password_here

# Database Configuration
POSTGRES_USER=miniflux
POSTGRES_PASSWORD=your_secure_db_password_here
```

生成安全令牌的示例：

```bash
# 生成随机 API Token
openssl rand -hex 32

# 生成随机密码
openssl rand -base64 24
```

### 步骤 5: 配置阅读偏好

编辑 `config/USER.md` 文件：

```bash
vim config/USER.md
```

根据你的兴趣修改领域权重、信源分级和内容过滤器。详见 [02-customization.md](02-customization.md)。

## 首次运行

### 启动服务

```bash
make up
```

这将启动：
- Miniflux RSS 阅读器 (http://localhost:8080)
- PostgreSQL 数据库

你会看到：

```
启动 Miniflux...
服务已启动，访问 http://localhost:8080
```

### 访问 Miniflux Web 界面

1. 打开浏览器访问 http://localhost:8080
2. 使用你在 `.env` 中设置的用户名和密码登录
3. 首次登录后，建议立即修改默认密码

### 添加第一个 RSS 订阅

#### 方法 1: 通过 Web 界面

1. 点击左上角的 "Feeds"
2. 点击 "Add Feed"
3. 输入 RSS 链接，例如：
   - 美团技术团队: `https://tech.meituan.com/feed/`
   - 酷壳: `https://coolshell.cn/feed`
4. 选择分类（或创建新分类）
5. 点击 "Subscribe"

#### 方法 2: 通过 OPML 文件

编辑 `config/feeds.opml` 文件，添加你的订阅：

```xml
<outline type="rss" text="订阅名称" title="订阅名称"
  xmlUrl="https://example.com/feed.xml" />
```

然后在 Miniflux 中导入：

1. 进入 "Feeds" -> "Import"
2. 选择 `config/feeds.opml` 文件
3. 点击 "Import"

### 测试日报生成

如果你已安装 OpenClaw CLI，可以手动触发一次日报生成：

```bash
# 进入 OpenClaw 工作目录
cd ~/.openclaw

# 运行 rss-collector skill
openclaw skill run rss-collector
```

或者使用自然语言指令：

```
生成今天的 RSS 日报
```

## 验证安装

### 运行健康检查

```bash
make test
```

预期输出：

```
=== RSS Daily Suite 健康检查 ===

检查 Docker 服务...
✓ Miniflux 运行中
✓ PostgreSQL 运行中

检查 Miniflux API...
✓ Miniflux API 响应正常

检查 MCP Server...
✓ MCP Server 已构建

检查配置文件...
✓ config/USER.md 存在
✓ config/channels.yml 存在

检查输出目录...
✓ 输出目录存在

=== 所有检查通过 ===
```

### 检查服务状态

```bash
# 查看运行中的容器
docker ps

# 查看日志
make logs

# 查看特定服务日志
docker logs rss-miniflux
docker logs rss-postgres
```

### 验证日报输出

检查日报是否正确生成：

```bash
ls -la ~/Documents/RSS-Daily/
```

你应该能看到生成的 Markdown 文件：

```
2024-01-15.md
2024-01-16.md
...
```

## 常见问题

### Q: Docker 服务无法启动

**症状**: `make up` 报错或容器立即退出

**解决方案**:

1. 检查端口是否被占用：
```bash
lsof -i :8080  # Miniflux 端口
lsof -i :5432  # PostgreSQL 端口
```

2. 查看容器日志：
```bash
docker logs rss-miniflux
docker logs rss-postgres
```

3. 清理并重新启动：
```bash
make down
make clean
make up
```

### Q: Miniflux API 返回 401

**症状**: 健康检查显示 "Miniflux API 无法访问"

**解决方案**:

1. 确认 `infrastructure/.env` 中的 `MINIFLUX_API_TOKEN` 已设置
2. 在 Miniflux Web 界面中生成 API Token：
   - 进入 "Settings" -> "API Keys"
   - 点击 "Create API Key"
   - 复制 Token 到 `.env` 文件
3. 重启服务：
```bash
make down
make up
```

### Q: 无法添加 RSS 订阅

**症状**: 添加订阅时提示 "Unable to fetch feed"

**解决方案**:

1. 确认 RSS URL 正确：
```bash
curl -I https://example.com/feed.xml
```

2. 对于微信公众号，需要先启动 WeWeChat：
```bash
make up-wechat
```

3. 检查网络连接（特别是使用代理时）

### Q: 日报没有自动生成

**症状**: `~/Documents/RSS-Daily/` 目录为空

**解决方案**:

1. 确认 OpenClaw CLI 已安装：
```bash
openclaw --version
```

2. 手动测试 skill：
```bash
openclaw skill run rss-collector
```

3. 检查 cron 任务是否启用：
```bash
openclaw cron list
```

4. 查看日志：
```bash
openclaw logs
```

### Q: 如何重置所有数据

**警告**: 这将删除所有数据！

```bash
make clean
```

然后重新初始化：
```bash
make init
make up
```

## 下一步

- [自定义配置指南](02-customization.md) - 深入了解如何配置阅读偏好
- [微信公众号设置](03-wechat-setup.md) - 学习如何订阅微信公众号
- [系统架构详解](04-architecture.md) - 了解系统工作原理

## 获取帮助

如果你遇到问题：

1. 查看 [GitHub Issues](https://github.com/your-org/rss-daily-suite/issues)
2. 运行 `make test` 检查常见问题
3. 查看服务日志 `make logs`
4. 提交新的 Issue，附上日志和配置信息
