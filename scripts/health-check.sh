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
