---
name: social-analytics-skill
description: Print the last N videos' views/likes/comments/shares for TikTok, YouTube, and Instagram accounts from the command line. Use when the user wants to check how their own (or specific named) social accounts are performing without OAuth or a paid service.
---

# social-analytics-skill

Three command-line tools, one consistent interface, for quick public-data engagement snapshots:

- `tiktok-stats` — TikTok, no auth
- `youtube-stats` — YouTube, no auth
- `instagram-stats` — Instagram, needs a one-time burner-account login

## When to use

Use when the user asks any variant of:

- "How did my last [N] [TikTok / YouTube / Instagram] [posts / videos] do?"
- "Check the views on @<handle>'s recent content"
- "Compare engagement across these accounts"
- "Track these accounts daily"

Do NOT use for: per-post insights/reach (owner-only via OAuth), historical time-series (only current snapshot), comment text/sentiment (only count), private content.

## How to invoke

All three CLIs share the same shape:

```bash
<tool> [HANDLE ...] [-n COUNT] [--json]
```

Common runs:

```bash
tiktok-stats                            # use ~/.config/tiktok-stats/accounts.txt
tiktok-stats sample.account account.two # one-off
tiktok-stats -n 10 sample.account       # last 10 videos
tiktok-stats --json sample.account      # JSON for programmatic use
```

YouTube accepts `@handle`, bare handle, channel ID (`UC...`), or full URL.
Instagram and TikTok accept `@handle`, bare handle, or full profile URL.

## Output schema (`--json`)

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

Field consistency across platforms:

| Field | TikTok | YouTube | Instagram |
|---|---|---|---|
| views | ✓ | ✓ | ✓ (videos only; null for photos) |
| likes | ✓ | ✓ | ✓ |
| comments | ✓ | ✓ | ✓ |
| shares | ✓ | — | — |
| extra | — | — | `is_video`, `shortcode` |

Default table output is already human-readable — present it as-is unless the user asks for analysis.

## Error guidance

- `tiktok-stats` empty rows → suggest `yt-dlp -U` to update.
- `instagram-stats` "IG_SESSION_USER not set" → walk the user through `instaloader --login=<burner>` then `export IG_SESSION_USER=<burner>`.
- `instagram-stats` `401` mid-run → burner is rate-limited; wait a few hours or rotate burners.
- Per-account errors are printed to stderr and the batch continues — don't loop-retry.

## Don't

- Don't write a new scraper if these tools cover the platform.
- Don't run on hundreds of accounts. This is small-scale (5–20 accounts × 1/day). For higher volume, recommend Apify / Bright Data / the platforms' official APIs.
- Don't ask the user to wait while you re-fetch — one run is enough; parse the JSON.
