# USAGE.md

Detailed usage for `tiktok-stats`, `youtube-stats`, and `instagram-stats`. All three CLIs share the same flags and config layout.

## Common pattern

```bash
<tool> [-n COUNT] [--json] [HANDLE ...]
```

- **Positional handles** — TikTok / Instagram `@handle` or YouTube `@handle` / channel ID / URL. You can pass several; they're fetched in parallel.
- **`-n COUNT` / `--count COUNT`** — how many recent videos/posts per account. Default `3`.
- **`--json`** — emit a JSON dict instead of a printable table. Good for piping into another tool.
- **No handles** — falls back to `~/.config/<tool>/accounts.txt` (one handle per line, `#` for comments).

If no handles are given and the accounts file doesn't exist, the tool exits with a help message.

## TikTok — `tiktok-stats`

### Examples

```bash
# Inline
tiktok-stats sample.account account.two

# From accounts file
tiktok-stats

# More videos
tiktok-stats -n 10 sample.account

# JSON for scripting
tiktok-stats --json sample.account | jq '.["sample.account"][0].views'
```

### Output fields

Per video: `id`, `url`, `upload_date`, `title`, `views`, `likes`, `comments`, `shares`.

### Accounts file

`~/.config/tiktok-stats/accounts.txt` — one handle per line:

```
# main accounts
account.one
sample.account

# partners
account.two
```

### Caveats

- Backed by `yt-dlp`. If `yt-dlp` breaks on a TikTok update, run `yt-dlp -U` to upgrade. Usually the maintainers ship a fix within a week.
- `yt-dlp` will emit an "impersonation warning" — harmless. Install `curl_cffi` (`pip install curl_cffi`) if you want it gone.
- At low volume (5–20 accounts × 1/day) no proxies needed. If you start hitting 429s, add `--sleep-interval 2` inside the script.

## YouTube — `youtube-stats`

### Examples

```bash
# By @handle
youtube-stats @MKBHD

# By channel ID (the UCxxx kind)
youtube-stats UCBJycsmduvYEL83R_U4JriQ

# By full URL
youtube-stats https://www.youtube.com/@MKBHD

# Many at once
youtube-stats @MKBHD @verge @WaveformPodcast
```

### Output fields

Per video: `id`, `url`, `upload_date`, `title`, `views`, `likes`, `comments`.
(YouTube doesn't expose a "shares" count publicly.)

### Accounts file

`~/.config/youtube-stats/accounts.txt`:

```
MKBHD
@verge
UCBJycsmduvYEL83R_U4JriQ
```

Mix `@handle`, bare handle, and channel ID freely.

### Caveats

- Works against any public channel.
- For private/unlisted videos, you'd need OAuth — see the [YouTube Data API](https://developers.google.com/youtube/v3/docs).

## Instagram — `instagram-stats`

### One-time login setup

Instagram blocks anonymous GraphQL since 2024. You need a session cookie, set up once:

```bash
# 1. Create a burner Instagram account in a browser. Use 2FA if you want.
# 2. Locally:
instaloader --login=<burner_username>
# (Prompts for password — and for a 2FA code if enabled.)

# 3. Export which session to use, in your shell rc:
echo 'export IG_SESSION_USER=<burner_username>' >> ~/.zshrc
exec $SHELL
```

Sessions live at `~/.config/instaloader/session-<username>`. They last ~weeks before Instagram invalidates them; re-run `instaloader --login=...` if you start seeing auth errors.

### Examples

```bash
instagram-stats natgeo
instagram-stats -n 5 natgeo @zuck
instagram-stats --json natgeo
```

### Output fields

Per post: `shortcode`, `url`, `upload_date`, `title` (first line of caption), `view_count` (videos only — `null` for photos), `like_count`, `comment_count`, `is_video`.

### Accounts file

`~/.config/instagram-stats/accounts.txt`:

```
sample.account
your.main.account
```

### Caveats

- **Use a burner.** Instagram occasionally bans accounts that fetch many profiles. The burner protects your main account.
- **Keep volume low.** A handful of accounts × 1–2x/day is fine. If you start seeing `429` or `401`, back off — don't retry in a loop.
- **No `shares`.** Instagram doesn't expose share counts on public posts (only inside the IG insights dashboard for your own posts).
- **Photo posts have no view count.** `view_count` is `null` for non-video posts. We surface this honestly rather than zeroing it out.

## Combining with cron / Slack / Telegram

Daily snapshot to disk:

```cron
0 9 * * *  /usr/local/bin/tiktok-stats --json > ~/daily-stats/tt-$(date +\%F).json
0 9 * * *  /usr/local/bin/youtube-stats --json > ~/daily-stats/yt-$(date +\%F).json
```

Telegram bot example (assumes you have a bot token + chat ID set as env):

```bash
#!/usr/bin/env bash
msg="$(tiktok-stats; echo; youtube-stats; echo; instagram-stats)"
curl -s "https://api.telegram.org/bot$TG_TOKEN/sendMessage" \
  --data-urlencode "chat_id=$TG_CHAT_ID" \
  --data-urlencode "text=$msg"
```

Slack via incoming webhook:

```bash
msg="$(tiktok-stats)"
curl -X POST -H 'Content-Type: application/json' \
  --data "{\"text\":\"\`\`\`$msg\`\`\`\"}" "$SLACK_WEBHOOK_URL"
```

## When this is the wrong tool

Switch to the platforms' official APIs if you need:

- Per-post **insights** (reach, impressions, profile visits, follower-vs-non-follower breakdown) — these are *only* available via OAuth on your own accounts.
- **Realtime / sub-minute** updates — these CLIs are designed for daily cadence.
- **Stories / Reels insights** — partial; some fields are owner-only.
- **More than a few hundred accounts** — at that point pay for Apify / Bright Data / similar; you'll burn through accounts otherwise.

Otherwise, you're in the sweet spot. Enjoy.
