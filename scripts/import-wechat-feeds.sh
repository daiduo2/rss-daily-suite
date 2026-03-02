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
