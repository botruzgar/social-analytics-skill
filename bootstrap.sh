#!/usr/bin/env bash
# Bootstrap installer for social-analytics-skill — designed for curl|bash.
#
#   curl -fsSL https://raw.githubusercontent.com/botruzgar/social-analytics-skill/main/bootstrap.sh | bash
#
# What it does:
#   1. Clones the repo to ~/.local/share/social-analytics-skill (or updates it if present).
#   2. Runs install.sh from inside it.
#
# Override the clone location with:   INSTALL_DIR=/some/path bash bootstrap.sh
# Override the branch with:           REF=develop bash bootstrap.sh

set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/botruzgar/social-analytics-skill.git}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/share/social-analytics-skill}"
REF="${REF:-main}"

bold() { printf "\033[1m%s\033[0m\n" "$*"; }
ok()   { printf "  \033[32m✓\033[0m %s\n" "$*"; }
err()  { printf "  \033[31m✗\033[0m %s\n" "$*"; }

if ! command -v git >/dev/null 2>&1; then
  err "git is required. Install it (Xcode CLT on macOS, apt/dnf/pacman elsewhere) and re-run."
  exit 1
fi

bold "Bootstrapping social-analytics-skill"

mkdir -p "$(dirname "$INSTALL_DIR")"

if [ -d "$INSTALL_DIR/.git" ]; then
  ok "repo already cloned at $INSTALL_DIR — pulling latest"
  git -C "$INSTALL_DIR" fetch --quiet origin "$REF"
  git -C "$INSTALL_DIR" checkout --quiet "$REF"
  git -C "$INSTALL_DIR" pull --quiet --ff-only origin "$REF"
else
  ok "cloning $REPO_URL → $INSTALL_DIR"
  git clone --quiet --depth 1 --branch "$REF" "$REPO_URL" "$INSTALL_DIR"
fi

ok "running install.sh"
bash "$INSTALL_DIR/install.sh"
