# AGENT.md

Guidance for AI coding agents (Claude Code, Cursor, Aider, etc.) on when and how to use the `social-analytics-skill` CLIs.

This document is also the body of [`skill/SKILL.md`](skill/SKILL.md), so if you're a Claude Code agent reading this through a loaded skill, you already have the context.

## What these tools are for

The repo ships three command-line tools that print recent video/post performance for accounts on TikTok, YouTube, and Instagram:

| CLI | Platform | Auth | Best for |
|---|---|---|---|
| `tiktok-stats` | TikTok | none | "How are my TikTok posts doing?" |
| `youtube-stats` | YouTube | none | "How are my YouTube videos doing?" |
| `instagram-stats` | Instagram | one-time burner login | "How are my Reels / posts doing?" |

All three share the same interface:

```bash
<tool> [HANDLE ...] [-n COUNT] [--json]
```

## When to invoke

Invoke a tool when the user asks any of:

- "How did my last <N> [TikTok / YouTube / Instagram] posts do?"
- "What are the views on @<handle>'s recent videos?"
- "Compare my engagement on platform X across these accounts"
- "Are my posts performing better this week than last?" (run twice, diff the JSON)
- "Track these accounts daily" (set up a cron with `--json` output)

**Don't invoke** for:

- Per-post **insights / impressions / reach** — those are owner-only via OAuth. Tell the user to use the platform's official API for those.
- **Historical** data — these CLIs only return what's currently visible on the profile. For time-series, you need to run repeatedly and store outputs.
- **Comments content or sentiment** — only count is returned. Pulling comment text means a different scraper.
- **Private / unlisted** videos.

## How to invoke

### Default usage (recommended)

If the user has populated `~/.config/<tool>/accounts.txt`, just run with no args:

```bash
tiktok-stats
youtube-stats
instagram-stats
```

You'll get a printable table per account. **Prefer this** for human-facing answers — the table is already nicely formatted.

### Inline handles

When the user names specific accounts in their request:

```bash
tiktok-stats sample.account account.two
youtube-stats @MKBHD @verge
instagram-stats natgeo zuck
```

### JSON for programmatic use

When you need to compare, filter, or feed into another tool:

```bash
tiktok-stats --json sample.account | jq '.["sample.account"][0].views'
```

JSON shape:

```json
{
  "sample.account": [
    {
      "id": "7650201852281326878",
      "url": "https://www.tiktok.com/@sample.account/video/...",
      "upload_date": "20260611",
      "title": "When dad says one quick office visit...",
      "views": 257,
      "likes": 10,
      "comments": 3,
      "shares": 2
    }
  ]
}
```

Field names are stable across platforms with two exceptions:

- YouTube has no `shares` field.
- Instagram returns `view_count` (`null` for photo posts), `like_count`, `comment_count`, plus `is_video`, `shortcode`.

### Number of items

Default is **3**. Bump with `-n` only when the user specifically asks for more (e.g. "last 10 videos", "last week's posts"):

```bash
tiktok-stats -n 10 sample.account
```

Resist running with `-n 50` "for safety" — slower, more chance of platform rate-limiting.

## Output you should present to the user

When the user asked a human question ("how did my last TikToks do?"), **prefer the table output** — it's already readable. Don't reformat unless asked.

When you need to summarize or compute (averages, totals, "which was best"), parse the `--json` output yourself. Do **not** ask the user to wait while you re-fetch; one fetch is enough.

## Error handling

| Symptom | What it means | What to do |
|---|---|---|
| `tiktok-stats` returns empty for all accounts | `yt-dlp` is stale or TikTok shipped a breaking change | Suggest the user run `yt-dlp -U`, then retry. |
| `youtube-stats` returns empty for a handle | Wrong handle / typo / private channel | Verify the handle resolves in a browser. |
| `instagram-stats` says `IG_SESSION_USER not set` | First-time setup not done | Walk the user through `instaloader --login=<burner>` + `export IG_SESSION_USER=...`. See `USAGE.md`. |
| `instagram-stats` says `No saved session for X` | Session expired or never logged in as X | Same fix: re-run `instaloader --login=X`. |
| `instagram-stats` says `401` / `Login required` mid-run | Burner got rate-limited or banned | Tell the user to wait a few hours, or create a fresh burner. |

If a single account in a batch fails, the tool prints `<handle>: error — ...` to stderr and continues with the rest. **Don't retry failed accounts** in a loop — Instagram especially will escalate.

## Things not to do

- **Don't write your own scraper** when these tools cover the platform. They handle the token / signature dance already.
- **Don't suggest paying for an API** before checking whether these tools answer the user's question. The user explicitly built this to avoid that.
- **Don't run on hundreds of accounts in one shot.** This is a small-scale tool. For high volume, point the user at Apify / Bright Data / official APIs.
- **Don't store credentials in code or config files you check in.** `instaloader` saves session cookies under `~/.config/instaloader/` — that's the right place. Never put a password in `accounts.txt`.

## If extending this

If a user asks you to add a new platform (Twitter/X, LinkedIn, Reddit), follow the same pattern:

1. New script `<platform>-stats` in `bin/`.
2. Same flags (`-n`, `--json`, no-arg fallback to `~/.config/<platform>-stats/accounts.txt`).
3. Same output schema where possible.
4. Document under "What's in the box" in `README.md` + add a section in `USAGE.md`.
5. Add a row to the table above and any platform-specific gotchas.

Maintain the parallelism — users (and agents) should never have to learn a new interface per platform.
