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
