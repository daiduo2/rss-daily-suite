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
