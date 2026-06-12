# social-analytics-skill

Three tiny CLIs that print the last N videos' performance for accounts on **TikTok**, **YouTube**, and **Instagram** — views, likes, comments, shares — straight to your terminal. No API keys, no SaaS, no dashboards.

Built for the case where you've got 5–20 accounts (yours, partners', competitors') and you want a daily look at how they're doing without paying for a tracking service or wiring up OAuth.

Also shipped as a **Claude Code skill** — installable in one line so other agents can use it on your behalf.

```
$ tiktok-stats sample.account

@sample.account
  DATE         VIEWS   LIKES   COMM  SHARE  TITLE
  2026-06-11     257      10      3      2  When dad says one quick office visit...
  2026-06-11     240       6      1      0  When the meeting starts before your jelly body loads
  2026-06-10     296       7      0      1  Your plant friend dragged you to leg day
```

## What's in the box

| CLI | Platform | Auth needed? | Backend |
|---|---|---|---|
| `tiktok-stats` | TikTok | No | `yt-dlp` |
| `youtube-stats` | YouTube | No | `yt-dlp` |
| `instagram-stats` | Instagram | Burner login, one-time | `instaloader` |

Each one supports the same shape:

```bash
tiktok-stats handle1 handle2          # one-off, last 3 videos each
tiktok-stats                          # uses your saved accounts list
tiktok-stats -n 10 handle1            # last 10 videos
tiktok-stats --json handle1           # machine-readable output
```

Same for `youtube-stats` and `instagram-stats`.

## Install

### One-liner (CLIs + Claude Code skill)

```bash
curl -fsSL https://raw.githubusercontent.com/botruzgar/social-analytics-skill/main/bootstrap.sh | bash
```

What this does:

1. Clones the repo to `~/.local/share/social-analytics-skill`.
2. Installs `yt-dlp` (via Homebrew or pipx) and `instaloader` (via pipx).
3. Symlinks `tiktok-stats`, `youtube-stats`, `instagram-stats` into `~/bin/`.
4. Seeds empty accounts files under `~/.config/{tiktok,youtube,instagram}-stats/accounts.txt`.
5. Installs the Claude Code skill into `~/.claude/skills/social-analytics-skill/`.

### Just the skill (CLIs already installed)

If the CLIs are already on PATH and you just want a different Claude Code env to pick up the skill:

```bash
mkdir -p ~/.claude/skills/social-analytics-skill && \
  curl -fsSL https://raw.githubusercontent.com/botruzgar/social-analytics-skill/main/skill/SKILL.md \
  -o ~/.claude/skills/social-analytics-skill/SKILL.md
```

### Manual

```bash
git clone https://github.com/botruzgar/social-analytics-skill.git
cd social-analytics-skill
./install.sh
```

See [USAGE.md](USAGE.md) for finer-grained control.

## Instagram one-time setup

Instagram killed anonymous scraping in 2024, so `instagram-stats` needs a session cookie. Use a **burner** account (Instagram occasionally bans accounts that look like scrapers, even at low volume).

```bash
# 1. Create a burner Instagram account in your browser (2 min, free).
# 2. Log in locally — instaloader writes a session file to ~/.config/instaloader/
instaloader --login=<burner_username>

# 3. Tell instagram-stats which session to use:
echo 'export IG_SESSION_USER=<burner_username>' >> ~/.zshrc   # or ~/.bashrc, ~/.config/fish/config.fish
```

New shell → `instagram-stats <handle>` works.

## Daily cadence

Drop one of these in `cron` / `launchd` / Raycast and you get a daily readout:

```bash
0 9 * * *  tiktok-stats > ~/daily-stats/tiktok-$(date +\%F).txt
0 9 * * *  youtube-stats > ~/daily-stats/youtube-$(date +\%F).txt
```

Or pipe the JSON output into a Slack/Telegram webhook, into Firestore, into Notion — whatever you like.

## Why this exists

The "official" path (TikTok Display API, YouTube Data API, Instagram Graph API) is the right answer for production. For "I just want to know if my last three posts did okay," it's overkill — multi-day OAuth review queues, business-account requirements, scopes you don't need.

`yt-dlp` is battle-tested against TikTok and YouTube. `instaloader` works fine on Instagram with a session cookie. At 5–20 accounts × 1/day you're nowhere near any rate limit. So we just wrap them in a friendly table-printer with an accounts file.

## Use it as a Claude Code skill

Other AI agents (Claude Code, etc.) can use these CLIs too. See [`skill/SKILL.md`](skill/SKILL.md) for the Claude Code skill manifest, and [AGENT.md](AGENT.md) for how an agent should reason about when and how to invoke each tool.

After installing, in any Claude Code session: `/social-analytics-skill <handle>` (or the agent will pick it up automatically when the task matches — e.g. "how did my last TikToks do?").

## Honest limitations

- **TikTok**: Works today (2026-06). `yt-dlp` periodically breaks on TikTok updates; usually fixed within a week. Run `yt-dlp -U` if you start getting empty output.
- **Instagram**: Burner accounts sometimes get rate-limited or banned. Don't run more than a few times a day. Keep the volume low.
- **YouTube**: Rock solid. The only one that's basically guaranteed to keep working.
- **No historical tracking**: Each run is a snapshot. If you want time-series, write the JSON output to disk daily and graph it yourself.

## License

MIT — see [LICENSE](LICENSE).
