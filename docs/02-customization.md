# 自定义配置指南

本文档详细介绍如何自定义 RSS Daily Suite 以满足你的个性化需求。

## 目录

1. [USER.md 配置详解](#usermd-配置详解)
2. [评分算法说明](#评分算法说明)
3. [添加自定义 RSS 订阅](#添加自定义-rss-订阅)
4. [配置推送渠道](#配置推送渠道)
5. [高级设置](#高级设置)

## USER.md 配置详解

`config/USER.md` 是系统的核心配置文件，定义了你的阅读偏好。

### 兴趣领域配置

```markdown
## 兴趣领域（权重 1-10）

| 领域 | 权重 | 关键词 |
|------|------|--------|
| AI/LLM 技术 | 10 | LLM, transformer, GPT, Claude, 大模型 |
| AI 工程 | 9 | MLOps, RAG, fine-tuning, agent |
| 系统架构 | 8 | distributed, microservices, cloud native |
| 开发工具 | 7 | CLI, automation, developer experience |
| 编程语言 | 6 | TypeScript, Python, Rust, Go |
| 科技行业 | 5 | startup, product, tech trends |
```

#### 权重说明

- **1-3**: 低兴趣，偶尔关注
- **4-6**: 中等兴趣，常规关注
- **7-8**: 高兴趣，优先阅读
- **9-10**: 极高兴趣，必读内容

#### 关键词配置

关键词用于匹配文章主题。建议使用：
- 英文术语（匹配更广泛）
- 中文关键词（针对中文内容）
- 同义词（提高匹配率）

示例：
```markdown
| AI/LLM 技术 | 10 | LLM, transformer, GPT, Claude, 大模型, 人工智能, 机器学习 |
```

### 信源分级

```markdown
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
```

#### 如何确定信源分级

**Tier 1 标准**：
- 内容深度高，有独特见解
- 更新频率适中（不过多）
- 与你的核心兴趣高度相关
- 经过时间验证的质量

**Tier 2 标准**：
- 内容质量良好
- 更新较频繁
- 作为信息补充来源

### 内容过滤器

```markdown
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
```

#### 自定义过滤器

添加新的排除规则：

```markdown
### 自动排除（-100分）

- 加密货币 / NFT / Web3 炒作
- 政治新闻
- 娱乐八卦
- 未经证实的传闻
- **你的自定义规则**（如：游戏新闻、体育新闻等）
```

### 输出偏好

```markdown
## 输出偏好

- 语言：中文
- 摘要长度：300字
- 每日文章数：6-8篇
- 推送时间：早上 8:00
```

#### 可配置项

| 配置项 | 说明 | 可选值 |
|--------|------|--------|
| 语言 | 摘要语言 | 中文、English |
| 摘要长度 | 每篇文章摘要字数 | 100-500字 |
| 每日文章数 | 每天推荐文章数量 | 3-15篇 |
| 推送时间 | 日报生成时间 | HH:MM 格式 |

## 评分算法说明

系统使用多维度评分算法对文章进行排序。

### 评分公式

```
总分 = 基础分 + 领域匹配分 + 信源加成 + 关键词匹配分 - 过滤器惩罚
```

### 各维度说明

#### 1. 基础分 (0-100)

基于文章元数据的初始评分：
- 文章长度（长文通常更深入）
- 发布时间（新文章略有加成）
- 作者历史表现

#### 2. 领域匹配分

```
领域匹配分 = 10 × 领域权重
```

示例：
- AI/LLM 技术（权重 10）→ +100 分
- 科技行业（权重 5）→ +50 分

#### 3. 信源加成

```
信源加成 = 基础分 × 信源系数
```

- Tier 1: 1.5x 加成
- Tier 2: 1.0x（无加成）

#### 4. 关键词匹配分

```
关键词匹配分 = 5 × 匹配关键词数量
```

#### 5. 过滤器惩罚

- 自动排除: -100 分（基本不会出现在结果中）
- 自动降级: -5 分

### 评分示例

假设一篇文章：
- 来自 "美团技术团队"（Tier 1）
- 主题是 "LLM 在推荐系统的应用"
- 匹配领域：AI/LLM 技术（权重 10）
- 匹配关键词：LLM、transformer、推荐系统

计算：
```
基础分: 70
领域匹配: 10 × 10 = 100
信源加成: 70 × 0.5 = 35
关键词匹配: 5 × 3 = 15
总分: 70 + 100 + 35 + 15 = 220
```

## 添加自定义 RSS 订阅

### 编辑 feeds.opml

打开 `config/feeds.opml`：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<opml version="2.0">
  <head>
    <title>My RSS Feeds</title>
  </head>
  <body>
    <!-- 你的自定义分类 -->
    <outline text="我的订阅" title="我的订阅">
      <outline type="rss" text="博客名称" title="博客名称"
        xmlUrl="https://example.com/feed.xml" />
    </outline>
  </body>
</opml>
```

### 寻找 RSS 订阅源

#### 技术博客

| 博客 | RSS URL |
|------|---------|
| 美团技术团队 | `https://tech.meituan.com/feed/` |
| 酷壳 | `https://coolshell.cn/feed` |
| 阮一峰 | `http://www.ruanyifeng.com/blog/atom.xml` |
| 张鑫旭 | `https://www.zhangxinxu.com/wordpress/feed/` |

#### 科技媒体

| 媒体 | RSS URL |
|------|---------|
| 36氪 | `https://rsshub.app/36kr/news/latest` |
| 量子位 | `https://rsshub.app/wechat/mpwxsearch/量子位` |
| PaperAgent | `https://rsshub.app/wechat/mpwxsearch/PaperAgent` |

#### 国际媒体

| 媒体 | RSS URL |
|------|---------|
| Hacker News | `https://news.ycombinator.com/rss` |
| GitHub Blog | `https://github.blog/feed/` |
| MIT Technology Review | `https://www.technologyreview.com/feed/` |

#### 使用 RSSHub

RSSHub 可以将许多网站转换为 RSS：

```
https://rsshub.app/ + 路由
```

示例：
- 微博: `https://rsshub.app/weibo/user/USER_ID`
- 知乎: `https://rsshub.app/zhihu/people/activities/USER_ID`
- B站: `https://rsshub.app/bilibili/user/video/USER_ID`

完整路由列表：[RSSHub 文档](https://docs.rsshub.app/)

### 导入到 Miniflux

#### 方法 1: Web 界面

1. 登录 Miniflux (http://localhost:8080)
2. 点击 "Feeds" -> "Import"
3. 选择 `config/feeds.opml` 文件
4. 点击 "Import"

#### 方法 2: API

```bash
curl -X POST http://localhost:8080/v1/import \
  -H "X-Auth-Token: YOUR_TOKEN" \
  -F "file=@config/feeds.opml"
```

## 配置推送渠道

编辑 `config/channels.yml` 配置推送渠道。

### Telegram

1. 创建 Bot：
   - 在 Telegram 中搜索 @BotFather
   - 发送 `/newbot`
   - 按提示完成创建
   - 保存 Token

2. 获取 Chat ID：
   - 给 Bot 发送一条消息
   - 访问 `https://api.telegram.org/botYOUR_TOKEN/getUpdates`
   - 找到 `chat.id`

3. 配置：

```yaml
channels:
  telegram:
    enabled: true
    bot_token: "${TELEGRAM_BOT_TOKEN}"
    chat_id: "${TELEGRAM_CHAT_ID}"
    format: markdown
```

4. 设置环境变量：

```bash
# infrastructure/.env
TELEGRAM_BOT_TOKEN=your_bot_token
TELEGRAM_CHAT_ID=your_chat_id
```

### Discord

1. 在 Discord 服务器中创建 Webhook：
   - 服务器设置 -> 集成 -> Webhook
   - 点击 "新建 Webhook"
   - 复制 Webhook URL

2. 配置：

```yaml
channels:
  discord:
    enabled: true
    webhook_url: "${DISCORD_WEBHOOK_URL}"
    username: "RSS Daily"
    format: markdown
```

3. 设置环境变量：

```bash
# infrastructure/.env
DISCORD_WEBHOOK_URL=https://discord.com/api/webhooks/...
```

### Slack

1. 创建 Incoming Webhook：
   - 访问 [Slack API](https://api.slack.com/messaging/webhooks)
   - 创建新的 Webhook
   - 选择目标频道
   - 复制 Webhook URL

2. 配置：

```yaml
channels:
  slack:
    enabled: true
    webhook_url: "${SLACK_WEBHOOK_URL}"
    username: "RSS Daily"
    icon_emoji: ":newspaper:"
    format: markdown
```

### 企业微信

1. 在群聊中添加机器人：
   - 群设置 -> 添加群机器人
   - 选择 "自定义"
   - 复制 Webhook 地址

2. 配置：

```yaml
channels:
  wecom:
    enabled: true
    webhook_url: "${WECOM_WEBHOOK_URL}"
    format: text
```

### 邮件

```yaml
channels:
  email:
    enabled: true
    smtp_host: "${SMTP_HOST}"
    smtp_port: "${SMTP_PORT}"
    smtp_user: "${SMTP_USER}"
    smtp_pass: "${SMTP_PASS}"
    to: "${EMAIL_TO}"
    format: html
```

示例（Gmail）：

```bash
# infrastructure/.env
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your.email@gmail.com
SMTP_PASS=your_app_password
EMAIL_TO=recipient@example.com
```

### 推送行为配置

```yaml
delivery:
  # 推送时间
  time: "08:00"

  # 批量推送（true）或单条推送（false）
  batch: true

  # 失败重试次数
  retries: 3

  # 超时时间（秒）
  timeout: 30
```

## 高级设置

### 自定义评分权重

如果你需要调整评分算法的权重，可以修改 skill 配置：

```bash
vim openclaw/skills/rss-collector/SKILL.md
```

找到评分公式部分，调整系数：

```markdown
Total Score = Base Score (0-100)
            + Domain Match (+10 × weight)
            + Source Tier Bonus (Tier 1: +50%, Tier 2: +0%)
            + Keyword Match (+5 per keyword)
            - Filter Penalty (-50 if excluded)
```

### 调整定时任务

编辑 cron 任务文件：

```bash
vim openclaw/cron/rss-daily.yml
```

修改 schedule：

```yaml
schedule: "0 8 * * *"  # 每天上午8:00
```

Cron 表达式格式：
```
┌───────────── 分钟 (0 - 59)
│ ┌───────────── 小时 (0 - 23)
│ │ ┌───────────── 日期 (1 - 31)
│ │ │ ┌───────────── 月份 (1 - 12)
│ │ │ │ ┌───────────── 星期 (0 - 6)
│ │ │ │ │
│ │ │ │ │
* * * * *
```

示例：
- `0 8 * * *` - 每天 8:00
- `0 8,20 * * *` - 每天 8:00 和 20:00
- `0 8 * * 1` - 每周一 8:00

### 启用调试模式

在 `infrastructure/.env` 中添加：

```env
DEBUG=true
LOG_LEVEL=debug
```

### 数据库备份策略

除了 `make backup`，你可以设置自动备份：

```bash
# 添加到 crontab
crontab -e

# 每天凌晨3点备份
0 3 * * * cd /path/to/rss-daily-suite && make backup
```

### 多用户配置

如果你想为多个用户配置不同的偏好：

1. 创建多个配置目录：
```
config/
  ├── user1/
  │   ├── USER.md
  │   └── channels.yml
  └── user2/
      ├── USER.md
      └── channels.yml
```

2. 修改 skill 读取对应用户的配置

## 配置示例

### 开发者配置

```markdown
## 兴趣领域

| 领域 | 权重 | 关键词 |
|------|------|--------|
| 编程语言 | 10 | TypeScript, Python, Rust, Go |
| 开发工具 | 9 | CLI, Git, Docker, Neovim |
| 系统架构 | 8 | microservices, distributed |
| AI/LLM | 7 | LLM, GPT, Claude |

## 信源分级

### Tier 1
- GitHub Blog
- Hacker News
- 酷壳

### Tier 2
- 36氪
- 量子位
```

### 产品经理配置

```markdown
## 兴趣领域

| 领域 | 权重 | 关键词 |
|------|------|--------|
| 产品设计 | 10 | UX, UI, product design |
| 科技行业 | 9 | startup, product, growth |
| AI 应用 | 8 | AI products, automation |

## 信源分级

### Tier 1
- 36氪
- 虎嗅
- 产品沉思录

### Tier 2
- 人人都是产品经理
```

## 下一步

- [微信公众号设置](03-wechat-setup.md) - 学习如何订阅微信公众号
- [系统架构详解](04-architecture.md) - 了解系统工作原理
