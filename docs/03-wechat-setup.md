# 微信公众号设置指南

本文档介绍如何使用 WeWeChat 订阅微信公众号内容。

## 目录

1. [什么是 WeWeChat](#什么是-wewechat)
2. [启动 WeWeChat 服务](#启动-wewechat-服务)
3. [登录微信](#登录微信)
4. [搜索公众号](#搜索公众号)
5. [获取 RSS 链接](#获取-rss-链接)
6. [添加到 Miniflux](#添加到-miniflux)
7. [常见问题](#常见问题)

## 什么是 WeWeChat

WeWeChat 是一个将微信公众号转换为 RSS 订阅源的工具。它通过以下方式工作：

1. 在 Docker 容器中运行一个微信客户端
2. 提供 Web 界面供你扫码登录微信
3. 将公众号文章转换为标准 RSS 格式
4. 你可以像订阅普通 RSS 一样订阅这些公众号

### 架构示意

```
┌──────────────┐      ┌──────────────┐      ┌──────────────┐
│   微信服务器  │──────▶│   WeWeChat   │──────▶│   RSS Feed   │
│  (公众号文章) │      │  (Docker)    │      │  (XML格式)   │
└──────────────┘      └──────────────┘      └──────────────┘
                                                    │
                                                    ▼
                                             ┌──────────────┐
                                             │   Miniflux   │
                                             │  (RSS Reader)│
                                             └──────────────┘
```

## 启动 WeWeChat 服务

### 方法一: 使用 Make 命令（推荐）

```bash
make up-wechat
```

输出：
```
启动 WeWeChat...
WeWeChat 已启动，访问 http://localhost:8081
```

### 方法二: 手动启动

```bash
cd infrastructure
docker-compose -f docker-compose.wewechat.yml up -d
```

### 验证启动

```bash
# 检查容器状态
docker ps | grep wewechat

# 访问健康检查端点
curl http://localhost:8081/health
```

## 登录微信

### 步骤 1: 访问 Web 界面

打开浏览器访问 http://localhost:8081

你会看到一个二维码页面：

```
┌─────────────────────────────────────┐
│                                     │
│         ┌───────────────┐           │
│         │   ▄▄▄  ▄▄▄    │           │
│         │   ███  ███    │           │
│         │   ▀▀▀  ▀▀▀    │           │
│         │   ▄▄▄  ▄▄▄    │           │
│         │   ███  ███    │           │
│         │   ▀▀▀  ▀▀▀    │           │
│         └───────────────┘           │
│                                     │
│    请使用微信扫一扫登录              │
│                                     │
└─────────────────────────────────────┘
```

### 步骤 2: 扫码登录

1. 打开手机微信
2. 点击右上角 "+" -> "扫一扫"
3. 扫描页面上的二维码
4. 在手机上确认登录

### 步骤 3: 确认登录状态

登录成功后，页面会显示：

```
┌─────────────────────────────────────┐
│  ✅ 登录成功                          │
│                                     │
│  用户名: 你的微信昵称                  │
│  状态: 在线                           │
│                                     │
│  [搜索公众号]  [查看订阅]             │
└─────────────────────────────────────┘
```

## 搜索公众号

### 通过 Web 界面搜索

1. 在 WeWeChat 页面点击 "搜索公众号"
2. 输入公众号名称或关键词
3. 点击搜索

示例：
```
搜索: 美团技术团队

结果:
┌─────────────────────────────────────┐
│  美团技术团队                         │
│  ★★★★★ 技术博客                      │
│  [获取 RSS]                          │
├─────────────────────────────────────┤
│  美团外卖                             │
│  ★★★☆☆ 官方账号                      │
│  [获取 RSS]                          │
└─────────────────────────────────────┘
```

### 通过命令行搜索

如果 WeWeChat 提供 API，可以使用 curl：

```bash
curl "http://localhost:8081/api/search?q=美团技术团队"
```

### 常见技术公众号推荐

| 公众号 | 领域 | 更新频率 |
|--------|------|----------|
| 美团技术团队 | 后端/架构 | 每周 |
| 阿里技术 | 分布式系统 | 每周 |
| 腾讯技术工程 | 工程实践 | 每周 |
| 字节跳动技术团队 | 基础架构 | 每周 |
| PaperAgent | AI/论文 | 每日 |
| 量子位 | AI/科技 | 每日 |
| 机器之心 | AI/ML | 每日 |
| InfoQ | 技术资讯 | 每日 |
| 极客时间 | 技术课程 | 每周 |
| 程序员的喵 | 编程/生活 | 每周 |

## 获取 RSS 链接

### 方法一: Web 界面获取

1. 在搜索结果中找到目标公众号
2. 点击 "获取 RSS" 按钮
3. 复制显示的 RSS URL

示例输出：
```
公众号: 美团技术团队
RSS URL: http://localhost:8081/feed/mpwx_美团技术团队

[复制链接] [在 Miniflux 中打开]
```

### 方法二: 构造 RSS URL

WeWeChat 的 RSS URL 格式通常为：

```
http://localhost:8081/feed/mpwx_{公众号名称}
```

示例：
- 美团技术团队: `http://localhost:8081/feed/mpwx_美团技术团队`
- 量子位: `http://localhost:8081/feed/mpwx_量子位`
- PaperAgent: `http://localhost:8081/feed/mpwx_PaperAgent`

### 方法三: 使用脚本批量获取

创建 `config/wechat-feeds.txt`：

```
# 格式: 公众号名称|RSS URL
美团技术团队|http://localhost:8081/feed/mpwx_美团技术团队
量子位|http://localhost:8081/feed/mpwx_量子位
PaperAgent|http://localhost:8081/feed/mpwx_PaperAgent
```

然后使用导入脚本：

```bash
make import-feeds
```

## 添加到 Miniflux

### 方法一: Web 界面添加

1. 登录 Miniflux (http://localhost:8080)
2. 点击 "Feeds" -> "Add Feed"
3. 填写信息：

```
Feed URL: http://localhost:8081/feed/mpwx_美团技术团队
Category: 技术博客（或创建新分类）
```

4. 点击 "Subscribe"

### 方法二: API 添加

```bash
# 设置变量
MINIFLUX_URL="http://localhost:8080"
MINIFLUX_TOKEN="your_api_token"

# 添加订阅
curl -X POST "${MINIFLUX_URL}/v1/feeds" \
  -H "X-Auth-Token: ${MINIFLUX_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "feed_url": "http://localhost:8081/feed/mpwx_美团技术团队",
    "category_id": 1
  }'
```

### 方法三: 批量导入

1. 编辑 `config/feeds.opml`，添加微信公众号：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<opml version="2.0">
  <head>
    <title>My RSS Feeds</title>
  </head>
  <body>
    <!-- 微信公众号 -->
    <outline text="微信公众号" title="微信公众号">
      <outline type="rss" text="美团技术团队" title="美团技术团队"
        xmlUrl="http://localhost:8081/feed/mpwx_美团技术团队" />
      <outline type="rss" text="量子位" title="量子位"
        xmlUrl="http://localhost:8081/feed/mpwx_量子位" />
      <outline type="rss" text="PaperAgent" title="PaperAgent"
        xmlUrl="http://localhost:8081/feed/mpwx_PaperAgent" />
    </outline>
  </body>
</opml>
```

2. 在 Miniflux 中导入：
   - Feeds -> Import
   - 选择 `config/feeds.opml`
   - 点击 Import

### 验证添加成功

1. 在 Miniflux 的 "Feeds" 页面查看新添加的公众号
2. 点击 "Refresh" 获取最新文章
3. 进入 "Unread" 查看文章列表

## 常见问题

### Q: 二维码无法显示

**症状**: 访问 http://localhost:8081 看不到二维码

**解决方案**:

1. 检查容器状态：
```bash
docker ps | grep wewechat
docker logs wewechat
```

2. 重启服务：
```bash
make down
make up-wechat
```

3. 检查端口占用：
```bash
lsof -i :8081
```

### Q: 扫码后无法登录

**症状**: 扫码后页面没有变化或提示登录失败

**解决方案**:

1. 确认手机网络正常
2. 尝试刷新页面重新扫码
3. 检查容器日志：
```bash
docker logs wewechat
```

4. 重启容器：
```bash
docker restart wewechat
```

### Q: RSS 链接返回空内容

**症状**: 添加 RSS 后没有文章

**解决方案**:

1. 确认 WeWeChat 已登录
2. 检查 RSS URL 格式是否正确
3. 手动访问 RSS URL 测试：
```bash
curl http://localhost:8081/feed/mpwx_公众号名称
```

4. 等待一段时间（公众号文章同步可能有延迟）

### Q: 微信账号被封禁

**症状**: 无法登录，提示账号异常

**注意事项**:

- WeWeChat 使用桌面微信协议，理论上与正常使用无异
- 但仍建议：
  - 使用小号登录
  - 不要频繁切换账号
  - 保持正常使用行为（偶尔发消息、看朋友圈）

### Q: 如何同时订阅多个公众号

**解决方案**:

1. 使用批量导入脚本：
```bash
make import-feeds
```

2. 或者创建批量添加脚本：

```bash
#!/bin/bash
# add-wechat-feeds.sh

FEEDS=(
  "美团技术团队"
  "量子位"
  "PaperAgent"
  "阿里技术"
)

for feed in "${FEEDS[@]}"; do
  curl -X POST "http://localhost:8080/v1/feeds" \
    -H "X-Auth-Token: ${MINIFLUX_API_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "{
      \"feed_url\": \"http://localhost:8081/feed/mpwx_${feed}\",
      \"category_id\": 1
    }"
done
```

### Q: RSS 更新频率

WeWeChat 的 RSS 更新频率取决于：
- 公众号本身的更新频率
- WeWeChat 的同步机制（通常是实时或几分钟延迟）

你可以在 Miniflux 中设置刷新频率：
- 进入 Feed 设置
- 修改 "Refresh Interval"

### Q: 如何退出登录

如果需要更换微信账号：

1. 停止容器：
```bash
docker stop wewechat
```

2. 删除容器（会清除登录状态）：
```bash
docker rm wewechat
```

3. 重新启动：
```bash
make up-wechat
```

## 安全建议

1. **使用小号**: 建议使用不常用的微信小号登录 WeWeChat
2. **本地访问**: WeWeChat 默认只监听 localhost，不要暴露到公网
3. **定期检查**: 定期查看微信账号状态，确保正常

## 替代方案

如果 WeWeChat 无法使用，可以考虑以下替代方案：

### RSSHub 微信公众号

RSSHub 提供微信公众号路由：

```
https://rsshub.app/wechat/mpwxsearch/公众号名称
```

示例：
- `https://rsshub.app/wechat/mpwxsearch/美团技术团队`
- `https://rsshub.app/wechat/mpwxsearch/量子位`

注意：RSSHub 的微信公众号路由可能不稳定。

### 第三方服务

- [Feeddd](https://feeddd.org/) - 微信公众号 RSS 聚合
- [Newlearner](https://newlearner.site/) - 提供常用公众号 RSS

## 下一步

- [自定义配置指南](02-customization.md) - 配置阅读偏好
- [系统架构详解](04-architecture.md) - 了解系统工作原理
