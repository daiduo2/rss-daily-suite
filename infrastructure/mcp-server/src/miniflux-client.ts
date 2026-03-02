/**
 * Miniflux API Client
 */

import { z } from "zod";

const EntrySchema = z.object({
  id: z.number(),
  user_id: z.number(),
  feed_id: z.number(),
  status: z.enum(["unread", "read", "removed"]),
  hash: z.string(),
  title: z.string(),
  url: z.string().url(),
  comments_url: z.string().url().optional(),
  published_at: z.string().datetime(),
  created_at: z.string().datetime(),
  content: z.string().optional(),
  author: z.string().optional(),
  share_code: z.string().optional().default(""),
  starred: z.boolean().optional().default(false),
  reading_time: z.number(),
  enclosures: z.array(z.any()).optional(),
  feed: z.object({
    id: z.number(),
    user_id: z.number(),
    category: z.object({
      id: z.number(),
      user_id: z.number(),
      title: z.string(),
    }),
    title: z.string(),
    site_url: z.string().url(),
    feed_url: z.string().url(),
  }).optional(),
  tags: z.array(z.any()).optional(),
});

export type Entry = z.infer<typeof EntrySchema>;

const FeedSchema = z.object({
  id: z.number(),
  user_id: z.number(),
  category: z.object({
    id: z.number(),
    user_id: z.number(),
    title: z.string(),
  }),
  title: z.string(),
  site_url: z.string().url(),
  feed_url: z.string().url(),
  checked_at: z.string().datetime(),
  next_check_at: z.string().datetime().optional(),
  parsing_error_count: z.number().optional().default(0),
  parsing_error_message: z.string().optional(),
  disabled: z.boolean().optional().default(false),
});

export type Feed = z.infer<typeof FeedSchema>;

export interface MinifluxConfig {
  baseUrl: string;
  apiToken: string;
}

export class MinifluxClient {
  private config: MinifluxConfig;

  constructor(config: MinifluxConfig) {
    this.config = config;
  }

  private async request<T>(
    endpoint: string,
    options: RequestInit = {}
  ): Promise<T> {
    const url = `${this.config.baseUrl}/v1${endpoint}`;
    const response = await fetch(url, {
      ...options,
      headers: {
        "X-Auth-Token": this.config.apiToken,
        "Content-Type": "application/json",
        ...options.headers,
      },
    });

    if (!response.ok) {
      const error = await response.text();
      throw new Error(`Miniflux API error: ${response.status} ${error}`);
    }

    if (response.status === 204) {
      return undefined as T;
    }

    return response.json() as Promise<T>;
  }

  async getUnreadEntries(params?: {
    limit?: number;
    offset?: number;
    feed_id?: number;
    category_id?: number;
  }): Promise<{ total: number; entries: Entry[] }> {
    const searchParams = new URLSearchParams();
    if (params?.limit) searchParams.append("limit", String(params.limit));
    if (params?.offset) searchParams.append("offset", String(params.offset));
    if (params?.feed_id) searchParams.append("feed_id", String(params.feed_id));
    if (params?.category_id) searchParams.append("category_id", String(params.category_id));
    searchParams.append("status", "unread");

    const query = searchParams.toString();
    const result = await this.request<{ total: number; entries: unknown[] }>(`/entries?${query}`);

    return {
      total: result.total,
      entries: result.entries.map(e => EntrySchema.parse(e)),
    };
  }

  async getEntry(entryId: number): Promise<Entry> {
    const result = await this.request<unknown>(`/entries/${entryId}`);
    return EntrySchema.parse(result);
  }

  async fetchFullContent(entryId: number): Promise<{ content: string; entry?: Entry }> {
    const result = await this.request<{ content: string; entry?: unknown }>(
      `/entries/${entryId}/fetch-content`,
      { method: "GET" }
    );

    return {
      content: result.content,
      entry: result.entry ? EntrySchema.parse(result.entry) : undefined,
    };
  }

  async markAsRead(entryId: number): Promise<void> {
    await this.request(`/entries`, {
      method: "PUT",
      body: JSON.stringify({
        entry_ids: [entryId],
        status: "read",
      }),
    });
  }

  async markMultipleAsRead(entryIds: number[]): Promise<void> {
    await this.request(`/entries`, {
      method: "PUT",
      body: JSON.stringify({
        entry_ids: entryIds,
        status: "read",
      }),
    });
  }

  async getFeeds(): Promise<Feed[]> {
    const result = await this.request<unknown[]>(`/feeds`);
    return result.map(f => FeedSchema.parse(f));
  }

  async searchEntries(query: string, limit: number = 20): Promise<{ total: number; entries: Entry[] }> {
    const searchParams = new URLSearchParams();
    searchParams.append("search", query);
    searchParams.append("limit", String(limit));

    const result = await this.request<{ total: number; entries: unknown[] }>(`/entries?${searchParams.toString()}`);

    return {
      total: result.total,
      entries: result.entries.map(e => EntrySchema.parse(e)),
    };
  }

  async getMe(): Promise<{ id: number; username: string; language: string; theme: string }> {
    return this.request(`/me`);
  }
}
