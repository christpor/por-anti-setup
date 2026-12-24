# por-anti-setup

One-command, idempotent setup skill for **Antigravity remote Ubuntu 24.04 VMs** (and fresh Ubuntu dev boxes).

Audits what is already installed, skips duplicates, sets up runtimes, browser QA, media/PDF/OCR tools, cloud CLIs, and lightweight AI-agent utilities — with zero logins, zero hardcoded secrets, and zero personal repo dependencies.

## Problem It Solves

Every fresh remote agent VM starts bare, and manual install prompts commonly hit:

- `AccessDenied` when `bun add -g` tries to write into a root-owned `/usr/local/bun`
- Duplicate downloads of packages that are already preinstalled (`docker`, `gcloud`, `node`, `rustc`)
- Interactive `apt` hangs when `DEBIAN_FRONTEND=noninteractive` is missing
- Unnecessary GPU-heavy packages on CPU-only cloud VMs

`por-anti-setup` replaces ad-hoc prompts with two verified scripts: a read-only auditor ([`scripts/check_remote.sh`](scripts/check_remote.sh)) and an idempotent installer ([`scripts/bootstrap_remote.sh`](scripts/bootstrap_remote.sh)).

## Quick Start

<details>
<summary>Clone and run in 30 seconds</summary>

```bash
git clone https://github.com/christpor/por-anti-setup.git
cd por-anti-setup

# 1. Read-only audit (add --strict to exit 1 if anything is missing)
bash scripts/check_remote.sh

# 2. Preview every action without changing the VM
bash scripts/bootstrap_remote.sh --dry-run

# 3. Install core only OR full stack
bash scripts/bootstrap_remote.sh --core-only
bash scripts/bootstrap_remote.sh --full
```

</details>

<details>
<summary>Install as an Antigravity skill</summary>

```bash
mkdir -p ~/.agents/skills ~/.gemini/config/skills
ln -sfn "$(pwd)" ~/.agents/skills/por-anti-setup
ln -sfn "$(pwd)" ~/.gemini/config/skills/por-anti-setup
```

</details>

## What It Checks and Installs

| Category | Tools |
| --- | --- |
| **Core (`apt`)** | `git`, `jq`, `ripgrep`, `fd-find`, `fzf`, `bat`, `gh`, `curl`, `unzip`, `build-essential` |
| **Runtimes** | `bun`, `uv`, `fnm` + Node LTS + `pnpm` (checks existing `rustc`/`cargo`) |
| **QA / Media / DB** | Playwright Chromium + deps, `ffmpeg`, `imagemagick`, `poppler-utils`, `tesseract-ocr`, `sqlite3`, `postgresql-client` (checks `docker`) |
| **Cloud CLIs** | `vercel`, `firebase-tools`, `supabase` (installed to `~/.bun/bin`; checks `gcloud`) |
| **Agent Packs A-D** | `yt-dlp`, `espeak-ng`, `gitleaks`, `ast-grep`, `shellcheck`, `shfmt`, `pandoc`, `typst`, `marp-cli`, `duckdb`, `xh`, `hyperfine`, `entr` |

## Deliberately Skipped

- Local video/image diffusion models, large Whisper/LLM weights, and Blender GPU renders (CPU-only VMs cannot run these well; offload GPU tasks to Google Colab or a GPU cloud instance)
- Deprecated or extreme-RAM research builds

## Security Guardrails

- **Zero credentials:** Scripts never run interactive logins, never read or print token files, never store API keys, and never touch `.private/`.
- **Safe defaults:** Global Bun packages install to user-space (`BUN_INSTALL="$HOME/.bun"`).
- **Recommended auth flow:** Connect GitHub and Google Cloud via Antigravity OAuth plugins, and provide Vercel/Supabase tokens via secure credential cards only when needed.

## Limitations

- On Antigravity Remote Agents, installed tools persist **only within the same conversation's VM**; a new conversation starts fresh.
- Do not host live production apps on a remote agent VM (no public IP, pauses when idle). Deploy live sites to Vercel, Cloud Run, Firebase, or Supabase.
- `check_remote.sh` verifies binary presence and basic auth presence — not upstream API validity or plan quotas.

## License

MIT — see [LICENSE](LICENSE).
