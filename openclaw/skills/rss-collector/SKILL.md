# Skill: rss-collector

## Description

Intelligent RSS collection and AI-powered daily digest generation.
Reads user preferences from USER.md, fetches unread articles, scores them,
and generates a personalized daily report.

## Invocation

### By Cron

```yaml
# cron/rss-daily.yml
name: rss-daily
schedule: "0 8 * * *"  # Daily at 8:00 AM
isolated: true
```

### By User

- "Run rss daily" - Generate today's digest
- "Fetch RSS" - Get latest articles

## Workflow

### Phase 0: Load Preferences

Read `config/USER.md` to understand:
- Interest domains with weights (1-10)
- Source tiers (Tier 1 / Tier 2)
- Content filters (include/exclude keywords)
- Output preferences

### Phase 1: Fetch Articles

Use MCP tool `get_unread_entries` to fetch unread articles (default: 40).

### Phase 2: Score Articles

```
Total Score = Base Score (0-100)
            + Domain Match (+10 × weight)
            + Source Tier Bonus (Tier 1: +50%, Tier 2: +0%)
            + Keyword Match (+5 per keyword)
            - Filter Penalty (-50 if excluded)
```

### Phase 3: Select & Fetch Content

Select top 6-8 articles by score.
Use `fetch_full_content` to get full text for each selected article.

### Phase 4: Generate Summaries

For each selected article:
- Generate 300-word Chinese summary
- Extract 3-5 keywords
- Determine importance level (Must-read / Recommended / Good-to-know)
- Write personalized recommendation reason

### Phase 5: Generate Report

Create Markdown report:
- Title: RSS Daily - YYYY-MM-DD
- Executive Summary (2-3 sentences)
- User Preference Match Overview
- Featured Articles (6-8)
- Topic Distribution
- Today's Insights
- Feedback Invitation

### Phase 6: Save Report

Save to `~/Documents/RSS-Daily/YYYY-MM-DD.md`

### Phase 7: Mark as Read

Use `mark_multiple_as_read` to mark selected articles as read.

### Phase 8: Push Notification

Send report to configured channels (if enabled).

## Dependencies

- MCP Server: miniflux
- Files: config/USER.md
- Output: ~/Documents/RSS-Daily/

## Configuration

User preferences are defined in `config/USER.md`:

```markdown
## 兴趣领域（权重 1-10）
| 领域 | 权重 | 关键词 |
|------|------|--------|
| AI/LLM | 10 | LLM, transformer |

## 信源分级
### Tier 1（1.5x 权重）
- Source A
- Source B
```
