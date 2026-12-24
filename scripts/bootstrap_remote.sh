#!/usr/bin/env bash
# Idempotent bootstrap for an Antigravity remote Ubuntu 24.04 VM.
# Never logs in, never prints/saves secrets, never touches .private/.
# Usage: bootstrap_remote.sh [--check-only | --dry-run | --core-only | --full]
set -euo pipefail

MODE="full"
for arg in "$@"; do
  case "$arg" in
    --check-only) MODE="check" ;;
    --dry-run) MODE="dry" ;;
    --core-only) MODE="core" ;;
    --full) MODE="full" ;;
    -h|--help)
      cat <<'EOF'
Usage: bootstrap_remote.sh [--check-only | --dry-run | --core-only | --full]
  --check-only  Run check_remote.sh only (no installs)
  --dry-run     Print every planned action without modifying the VM
  --core-only   Install core apt CLI tools + runtimes (bun, uv, fnm, node, pnpm)
  --full        Core + QA/media/DB/cloud CLIs + lightweight Packs A-D (default)
EOF
      exit 0
      ;;
    *) echo "Unknown arg: $arg" >&2; exit 2 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$HOME/.local/share/fnm:/opt/nvm/current/bin:/opt/cargo/bin:$HOME/.duckdb/cli/latest:/opt/antigravity/bin:$PATH"
export BUN_INSTALL="$HOME/.bun"
export DEBIAN_FRONTEND=noninteractive

run() {
  if [ "$MODE" = "dry" ]; then
    echo "[dry-run] $*"
  else
    "$@"
  fi
}

if [ "$MODE" = "check" ]; then
  exec "$SCRIPT_DIR/check_remote.sh"
fi

echo "=== Preflight (mode=$MODE) ==="
if command -v free >/dev/null 2>&1; then
  free -h | awk '/^Mem:/ {printf "RAM available: %s / %s\n", $7, $2}'
fi
if command -v df >/dev/null 2>&1; then
  df -h / | awk 'NR==2 {printf "Disk free:     %s / %s (%s used)\n", $4, $2, $5}'
fi

# Phase 1: Core apt tools
apt_core=(git jq ripgrep fd-find fzf bat gh curl unzip build-essential)
missing_core=()
for p in "${apt_core[@]}"; do
  dpkg -s "$p" >/dev/null 2>&1 || missing_core+=("$p")
done
if [ "${#missing_core[@]}" -gt 0 ]; then
  echo "=== Phase 1: Core apt (${missing_core[*]}) ==="
  run sudo apt-get update -qq
  run sudo apt-get install -y -qq "${missing_core[@]}"
else
  echo "=== Phase 1: Core apt (all present) ==="
fi

# Phase 2: Runtimes (user-space friendly; skip if already installed)
echo "=== Phase 2: Runtimes ==="
run mkdir -p "$HOME/.local/bin" "$HOME/.bun/bin"
if ! command -v bun >/dev/null 2>&1; then
  run bash -c 'curl -fsSL https://bun.sh/install | bash'
fi
if ! command -v uv >/dev/null 2>&1; then
  run bash -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'
fi
if ! command -v fnm >/dev/null 2>&1; then
  run bash -c 'curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell'
fi
if ! command -v node >/dev/null 2>&1 && command -v fnm >/dev/null 2>&1 && [ "$MODE" != "dry" ]; then
  eval "$(fnm env --shell bash)"
  fnm install --lts
  fnm default lts-latest || true
fi
if ! command -v pnpm >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
  run npm install -g pnpm
fi

# Ensure ~/.local/bin and ~/.bun/bin on PATH in future shells
if [ "$MODE" != "dry" ]; then
  # shellcheck disable=SC2016
  grep -q '\.local/bin' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
  # shellcheck disable=SC2016
  grep -q '\.bun/bin' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.bun/bin:$PATH"' >> "$HOME/.bashrc"
fi

if [ "$MODE" = "core" ]; then
  echo "=== Core complete ==="
  exec "$SCRIPT_DIR/check_remote.sh"
fi

# Phase 3: Heavy QA, media, PDF, OCR, DB, cloud CLIs (no logins!)
echo "=== Phase 3: QA, media, DB & cloud CLIs ==="
apt_heavy=(ffmpeg imagemagick poppler-utils tesseract-ocr sqlite3 postgresql-client espeak-ng shellcheck shfmt pandoc entr hyperfine)
missing_heavy=()
for p in "${apt_heavy[@]}"; do
  dpkg -s "$p" >/dev/null 2>&1 || missing_heavy+=("$p")
done
if [ "${#missing_heavy[@]}" -gt 0 ]; then
  run sudo apt-get update -qq
  run sudo apt-get install -y -qq "${missing_heavy[@]}"
fi

if [ ! -d "/opt/ms-playwright" ] && [ ! -d "$HOME/.cache/ms-playwright" ]; then
  run npx --yes playwright install --with-deps chromium
else
  echo "  OK Playwright Chromium cache already present"
fi

# User-space BUN_INSTALL avoids AccessDenied on root-owned /usr/local/bun
bun_pkgs=()
command -v vercel >/dev/null 2>&1 || bun_pkgs+=(vercel)
command -v firebase >/dev/null 2>&1 || bun_pkgs+=(firebase-tools)
command -v supabase >/dev/null 2>&1 || bun_pkgs+=(supabase)
command -v ast-grep >/dev/null 2>&1 || bun_pkgs+=(@ast-grep/cli)
command -v marp >/dev/null 2>&1 || bun_pkgs+=(@marp-team/marp-cli)
if [ "${#bun_pkgs[@]}" -gt 0 ]; then
  run env BUN_INSTALL="$HOME/.bun" bun add -g "${bun_pkgs[@]}"
fi

# Phase 4: Standalone lightweight binaries
echo "=== Phase 4: Standalone CLIs (yt-dlp, gitleaks, typst, xh, duckdb) ==="
if ! command -v yt-dlp >/dev/null 2>&1; then
  run bash -c 'curl -fsSL https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp -o "$HOME/.local/bin/yt-dlp" && chmod +x "$HOME/.local/bin/yt-dlp"'
fi
if ! command -v gitleaks >/dev/null 2>&1; then
  run bash -c 'V=$(curl -fsSLI -o /dev/null -w "%{url_effective}" https://github.com/gitleaks/gitleaks/releases/latest | sed "s|.*/v||"); curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/v${V}/gitleaks_${V}_linux_x64.tar.gz" | tar -xz -C /tmp gitleaks && mv /tmp/gitleaks "$HOME/.local/bin/gitleaks" && chmod +x "$HOME/.local/bin/gitleaks"'
fi
if ! command -v typst >/dev/null 2>&1; then
  run bash -c 'curl -fsSL https://github.com/typst/typst/releases/latest/download/typst-x86_64-unknown-linux-musl.tar.xz | tar -xJ -C /tmp && mv /tmp/typst-x86_64-unknown-linux-musl/typst "$HOME/.local/bin/typst" && rm -rf /tmp/typst-x86_64-unknown-linux-musl && chmod +x "$HOME/.local/bin/typst"'
fi
if ! command -v xh >/dev/null 2>&1; then
  run bash -c 'T=$(curl -fsSLI -o /dev/null -w "%{url_effective}" https://github.com/ducaale/xh/releases/latest | sed "s|.*/||"); curl -fsSL "https://github.com/ducaale/xh/releases/download/${T}/xh-${T}-x86_64-unknown-linux-musl.tar.gz" | tar -xz -C /tmp && mv "/tmp/xh-${T}-x86_64-unknown-linux-musl/xh" "$HOME/.local/bin/xh" && rm -rf "/tmp/xh-${T}-x86_64-unknown-linux-musl" && chmod +x "$HOME/.local/bin/xh"'
fi
if ! command -v duckdb >/dev/null 2>&1; then
  run bash -c 'curl -fsSL https://install.duckdb.org | sh && [ -x "$HOME/.duckdb/cli/latest/duckdb" ] && ln -sfn "$HOME/.duckdb/cli/latest/duckdb" "$HOME/.local/bin/duckdb"'
fi

echo "=== Phase 5: Verify ==="
if [ "$MODE" = "dry" ]; then
  echo "[dry-run] would run check_remote.sh"
else
  "$SCRIPT_DIR/check_remote.sh"
fi
