#!/usr/bin/env bash
# social-analytics-skill install script
#
# - Symlinks bin/{tiktok,youtube,instagram}-stats into ~/bin (or $BIN_DIR)
# - Installs yt-dlp + instaloader if missing
# - Seeds empty accounts files under ~/.config/<tool>/
# - Drops the Claude Code skill into ~/.claude/skills/social-analytics-skill/
#
# Override the install location with: BIN_DIR=/usr/local/bin ./install.sh
# Skip the Claude skill step with: INSTALL_SKILL=0 ./install.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="${BIN_DIR:-$HOME/bin}"

bold() { printf "\033[1m%s\033[0m\n" "$*"; }
ok()   { printf "  \033[32m✓\033[0m %s\n" "$*"; }
warn() { printf "  \033[33m!\033[0m %s\n" "$*"; }
err()  { printf "  \033[31m✗\033[0m %s\n" "$*"; }

bold "Installing social-analytics-skill"

# 1. Install yt-dlp
if command -v yt-dlp >/dev/null 2>&1; then
  ok "yt-dlp already installed ($(yt-dlp --version 2>/dev/null))"
else
  if command -v brew >/dev/null 2>&1; then
    brew install yt-dlp && ok "yt-dlp installed via Homebrew"
  elif command -v pipx >/dev/null 2>&1; then
    pipx install yt-dlp && ok "yt-dlp installed via pipx"
  else
    err "Need brew or pipx to install yt-dlp. Install one of them and re-run."
    exit 1
  fi
fi

# 2. Install instaloader
if command -v instaloader >/dev/null 2>&1; then
  ok "instaloader already installed ($(instaloader --version 2>/dev/null))"
else
  if command -v pipx >/dev/null 2>&1; then
    pipx install instaloader && ok "instaloader installed via pipx"
  elif command -v brew >/dev/null 2>&1; then
    brew install pipx && pipx install instaloader && ok "instaloader installed via pipx (after installing pipx)"
  else
    warn "Could not install instaloader (need pipx or brew). instagram-stats will not work until you install it manually."
  fi
fi

# 3. Symlink the CLIs
mkdir -p "$BIN_DIR"
for tool in tiktok-stats youtube-stats instagram-stats; do
  target="$BIN_DIR/$tool"
  source="$REPO_DIR/bin/$tool"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    ok "$tool already linked at $target"
  elif [ -e "$target" ]; then
    warn "$target already exists and is not our symlink — leaving it alone. Remove it and re-run if you want to install."
  else
    ln -s "$source" "$target" && ok "linked $tool → $target"
  fi
done

# 4. Seed accounts files
for tool in tiktok-stats youtube-stats instagram-stats; do
  cfg_dir="$HOME/.config/$tool"
  cfg_file="$cfg_dir/accounts.txt"
  mkdir -p "$cfg_dir"
  if [ ! -e "$cfg_file" ]; then
    cat > "$cfg_file" <<EOF
# One handle per line. Lines starting with # are ignored.
# Run \`$tool\` with no args to use this list.
EOF
    ok "seeded $cfg_file"
  else
    ok "$cfg_file already exists — left alone"
  fi
done

# 5. Install the Claude Code skill (so other Claude agents can use these CLIs)
if [ "${INSTALL_SKILL:-1}" = "1" ]; then
  skill_dir="$HOME/.claude/skills/social-analytics-skill"
  mkdir -p "$skill_dir"
  if cp "$REPO_DIR/skill/SKILL.md" "$skill_dir/SKILL.md"; then
    ok "Claude Code skill installed at $skill_dir/SKILL.md"
  else
    warn "Could not install Claude Code skill (couldn't copy SKILL.md)"
  fi
fi

echo
bold "Next steps"
echo "  - Edit ~/.config/tiktok-stats/accounts.txt (and youtube / instagram) with the handles you want."
echo "  - For Instagram, log in once:"
echo "      instaloader --login=<burner_username>"
echo "      export IG_SESSION_USER=<burner_username>   # add this to your shell rc"
echo "  - Then: tiktok-stats   (or pass handles inline)"
echo
case ":$PATH:" in
  *":$BIN_DIR:"*) ok "$BIN_DIR is already on your PATH" ;;
  *) warn "$BIN_DIR is NOT on your PATH yet. Add: export PATH=\"$BIN_DIR:\$PATH\" to your shell rc." ;;
esac
