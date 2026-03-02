# RSS Daily Suite Makefile

.PHONY: help init up down setup-wechat import-feeds test enable-cron logs backup build-mcp clean up-wechat up-rsshub

# 默认目标
help:
	@echo "RSS Daily Suite - 可用命令:"
	@echo ""
	@echo "  make init           - 初始化项目（检查依赖、生成配置）"
	@echo "  make up             - 启动所有服务"
	@echo "  make down           - 停止所有服务"
	@echo "  make up-wechat      - 启动 WeWeChat（微信公众号）"
	@echo "  make up-rsshub      - 启动 RSSHub"
	@echo "  make setup-wechat   - 配置 WeWeChat（微信公众号）"
	@echo "  make import-feeds   - 导入订阅源到 Miniflux"
	@echo "  make test           - 运行健康检查"
	@echo "  make enable-cron    - 启用定时任务"
	@echo "  make logs           - 查看服务日志"
	@echo "  make backup         - 备份数据"
	@echo "  make build-mcp      - 构建 MCP Server"
	@echo "  make clean          - 清理容器和数据"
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
