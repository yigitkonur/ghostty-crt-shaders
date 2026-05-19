#!/usr/bin/env bash
# ghostty-crt-shaders installer.
#
#   curl -fsSL https://raw.githubusercontent.com/yigitkonur/ghostty-crt-shaders/main/install.sh | bash
#
# What this does:
#   1. Clones the repo to $XDG_DATA_HOME/ghostty-crt-shaders (default ~/.local/share/…).
#   2. Symlinks bin/ghostty-crt into ~/.local/bin/ghostty-crt.
#   3. Reminds the user to add ~/.local/bin to $PATH if it isn't already.
#   4. Runs `ghostty-crt install` so the shaders are copied into the Ghostty
#      config dir and a managed block is added to ~/.config/ghostty/config
#      in `default` mode (no shader active yet — you opt in with `ghostty-crt on`).

set -euo pipefail

REPO_URL="${GHOSTTY_CRT_REPO_URL:-https://github.com/yigitkonur/ghostty-crt-shaders.git}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/ghostty-crt-shaders"
BIN_DIR="$HOME/.local/bin"

color() { [[ -t 1 ]] && printf '\033[%sm%s\033[0m' "$1" "$2" || printf '%s' "$2"; }
ok()   { echo "$(color "32" "✓") $*"; }
info() { echo "$(color "36" "→") $*"; }
warn() { echo "$(color "33" "!") $*" >&2; }
die()  { echo "$(color "31" "✗") $*" >&2; exit 1; }

command -v git >/dev/null || die "git required"
command -v jq  >/dev/null || die "jq required (brew install jq)"

# 1. Clone or update.
if [[ -d "$DATA_DIR/.git" ]]; then
  info "updating existing checkout in $DATA_DIR"
  git -C "$DATA_DIR" pull --ff-only --quiet
else
  info "cloning $REPO_URL → $DATA_DIR"
  mkdir -p "$(dirname "$DATA_DIR")"
  git clone --depth 1 --quiet "$REPO_URL" "$DATA_DIR"
fi
ok "repo ready"

# 2. Symlink the CLI.
mkdir -p "$BIN_DIR"
ln -sf "$DATA_DIR/bin/ghostty-crt" "$BIN_DIR/ghostty-crt"
ok "linked $BIN_DIR/ghostty-crt → $DATA_DIR/bin/ghostty-crt"

# 3. PATH hint.
case ":$PATH:" in
  *":$BIN_DIR:"*) ok "$BIN_DIR is on \$PATH" ;;
  *) warn "$BIN_DIR is not on \$PATH yet. Add this line to your shell rc:"
     echo "    export PATH=\"$BIN_DIR:\$PATH\"" ;;
esac

# 4. First-run install: copy shaders + add managed block (in `default` mode).
info "running first-run setup (\`ghostty-crt install\`)"
"$DATA_DIR/bin/ghostty-crt" install

cat <<EOF

Done. Try:
    ghostty-crt          # interactive picker
    ghostty-crt on       # turn CRT on
    ghostty-crt red      # switch to red and reload
    ghostty-crt status   # see current state

If your Ghostty is already running, the first \`ghostty-crt on\` will
hot-reload it via SIGUSR2. No restart needed.
EOF
