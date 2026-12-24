#!/usr/bin/env bash
# Read-only audit of an Antigravity remote Ubuntu VM.
# Never modifies the system and never prints tokens or secrets.
# Usage: check_remote.sh [--strict]
set -u

STRICT=0
for arg in "$@"; do
  case "$arg" in
    --strict) STRICT=1 ;;
    -h|--help)
      echo "Usage: check_remote.sh [--strict]"
      echo "  --strict  Exit 1 if any checked tool is missing."
      exit 0
      ;;
    *) echo "Unknown arg: $arg" >&2; exit 2 ;;
  esac
done

# Normalize PATH unless explicitly stripped via CHECK_REMOTE_RAW_PATH=1 (for negative-path testing)
if [ "${CHECK_REMOTE_RAW_PATH:-0}" != "1" ]; then
  export PATH="$HOME/.local/bin:$HOME/.bun/bin:$HOME/.local/share/fnm:/opt/nvm/current/bin:/opt/cargo/bin:$HOME/.duckdb/cli/latest:/opt/antigravity/bin:$PATH"
fi

MISS=0
HAVE=0

check_cmd() {
  local label="$1"
  shift
  local found=""
  for c in "$@"; do
    if command -v "$c" >/dev/null 2>&1; then
      found="$c"
      break
    fi
  done
  if [ -n "$found" ]; then
    HAVE=$((HAVE + 1))
    printf "  OK    %-18s (%s)\n" "$label" "$(command -v "$found")"
  else
    MISS=$((MISS + 1))
    printf "  MISS  %-18s\n" "$label"
  fi
}

echo "=== HARDWARE & OS ==="
echo "OS:   $(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"' || uname -s)"
echo "CPU:  $(nproc 2>/dev/null || echo '?') vCPUs"
if command -v free >/dev/null 2>&1; then
  free -h | awk '/^Mem:/ {printf "RAM:  %s total, %s available\n", $2, $7}'
fi
if command -v df >/dev/null 2>&1; then
  df -h / | awk 'NR==2 {printf "DISK: %s total, %s free (%s used)\n", $2, $4, $5}'
fi
if command -v nvidia-smi >/dev/null 2>&1; then
  echo "GPU:  $(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -n1)"
else
  echo "GPU:  none (CPU-only)"
fi

echo "=== CORE & RUNTIMES ==="
check_cmd git git
check_cmd jq jq
check_cmd rg rg
check_cmd fd fdfind fd
check_cmd fzf fzf
check_cmd bat batcat bat
check_cmd gh gh
check_cmd curl curl
check_cmd unzip unzip
check_cmd gcc gcc
check_cmd bun bun
check_cmd uv uv
check_cmd node node
check_cmd pnpm pnpm
check_cmd rustc rustc

echo "=== QA, MEDIA, DB, CONTAINERS ==="
check_cmd playwright playwright
check_cmd ffmpeg ffmpeg
check_cmd convert convert
check_cmd pdftotext pdftotext
check_cmd tesseract tesseract
check_cmd sqlite3 sqlite3
check_cmd psql psql
check_cmd docker docker

echo "=== CLOUD CLIS (no tokens printed) ==="
check_cmd vercel vercel
check_cmd firebase firebase
check_cmd supabase supabase
check_cmd gcloud gcloud

echo "=== AGENT PACKS A-D ==="
check_cmd yt-dlp yt-dlp
check_cmd espeak-ng espeak-ng
check_cmd gitleaks gitleaks
check_cmd ast-grep ast-grep sg
check_cmd shellcheck shellcheck
check_cmd shfmt shfmt
check_cmd pandoc pandoc
check_cmd typst typst
check_cmd marp marp
check_cmd duckdb duckdb
check_cmd xh xh
check_cmd hyperfine hyperfine
check_cmd entr entr

echo "=== AUTH STATUS (read-only) ==="
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  echo "  gh:       authenticated"
else
  echo "  gh:       not authenticated"
fi
if [ -s /opt/antigravity/tokens/google-cloud-agy-remote-beta/access_token ] || [ -f "$HOME/.config/gcloud/credentials.db" ]; then
  echo "  gcloud:   credentials present"
else
  echo "  gcloud:   not connected"
fi

echo "=== SUMMARY: ok=$HAVE miss=$MISS ==="
if [ "$STRICT" -eq 1 ] && [ "$MISS" -gt 0 ]; then
  exit 1
fi
exit 0
