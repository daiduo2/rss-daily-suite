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
