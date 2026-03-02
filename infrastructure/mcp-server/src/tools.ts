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
