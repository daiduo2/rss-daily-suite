# Skill: rss-feedback

## Description

Collect user feedback on RSS articles and automatically optimize reading preferences.

## Invocation

### By User

- "喜欢 [article title]" - Mark article as liked
- "不喜欢 [article title]" - Mark article as not interested
- "RSS 反馈" - View weekly feedback statistics

### By Cron

```yaml
# cron/rss-feedback.yml
name: rss-feedback
schedule: "0 4 * * 0"  # Weekly on Sunday at 4:00 AM
isolated: true
```

## Workflow

### Collect Feedback

When user says "喜欢 XXX":
1. Search article by title using `search_entries`
2. Record feedback to SOUL.md
3. Update reading statistics

### Weekly Optimization (Cron)

Every Sunday at 4:00 AM:
1. Read feedback log from SOUL.md
2. Analyze patterns
3. Update USER.md with new weights
4. Generate weekly feedback report

## Dependencies

- MCP Server: miniflux
- Files: SOUL.md, USER.md
