---
name: por-anti-setup
description: Audit and idempotently bootstrap a remote Antigravity Ubuntu 24.04 VM with core runtimes, Playwright QA, media, DB, cloud, and lightweight agent CLIs.
argument-hint: "[--check-only | --dry-run | --core-only | --full]"
---

# Por Anti Setup

Audit and bootstrap a fresh **Antigravity remote Ubuntu 24.04 VM** with essential dev, QA, media, cloud, and lightweight AI-agent tools — idempotently, safely, and with zero secret leaks.

## Rules (Non-Negotiable)

1. **Audit first:** Run `scripts/check_remote.sh` before installing anything.
2. **Dry-run on new machines:** Run `scripts/bootstrap_remote.sh --dry-run` before your first install.
3. **Zero raw secrets:** Never ask users to paste API keys/tokens in chat, never commit `.env*` or `.private/`, and never print token files.
   - GitHub (`gh`/`git`): connect via the Antigravity GitHub plugin and attach private repos to your Project so scoped tokens avoid HTTP `403`.
   - Vercel / Supabase: use secure credential cards (`VERCEL_TOKEN`, `SUPABASE_ACCESS_TOKEN`).
   - Google Cloud / Firebase: use the Google Cloud OAuth plugin instead of raw JSON keys.
4. **CPU-only defaults:** Skip local video/image diffusion models, large Whisper/LLM weights, and Blender GPU renders on CPU-only VMs. Use Google Colab or cloud GPUs when needed.

## Workflow

```bash
# 1. Read-only audit (add --strict to exit 1 if any tool is missing)
bash scripts/check_remote.sh

# 2. Preview planned actions with zero changes
bash scripts/bootstrap_remote.sh --dry-run

# 3. Install core only OR full stack (skips already-installed tools)
bash scripts/bootstrap_remote.sh --core-only
bash scripts/bootstrap_remote.sh --full
```

## Notes for Agents

- **Root-owned `/usr/local/bun`:** `bootstrap_remote.sh` sets `BUN_INSTALL="$HOME/.bun"` so global installs never hit `AccessDenied`.
- **Persistence:** Packages and files persist only inside the same Antigravity remote conversation VM; a new conversation starts fresh.
- **No live hosting here:** Do not host production sites on a remote agent VM (no public IP, pauses when idle). Deploy live apps to Vercel, Cloud Run, Firebase, or Supabase.
