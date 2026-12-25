# por-anti-setup

One-command audit and bootstrap script for **Google Antigravity Remote Agent VMs** (Ubuntu 24.04) and fresh Ubuntu dev boxes.

Checks what is already installed, skips duplicates, installs the missing dev/QA/media/cloud CLIs safely into user-space, and prints a clean verification report. Zero logins, zero hardcoded secrets, zero personal repo dependencies.

## Demo Video (30s)

**Clean White 16:9 YouTube Version (`1280×720`, English + Khmer):**

https://github.com/christpor/por-anti-setup/raw/main/assets/por-anti-setup-youtube.mp4

- **Watch / Download (16:9 YouTube, White):** [por-anti-setup-youtube.mp4](assets/por-anti-setup-youtube.mp4)
- **Watch / Download (9:16 Vertical Reel, Dark):** [por-anti-setup-reel.mp4](assets/por-anti-setup-reel.mp4)

![por-anti-setup 16:9 white-background preview](assets/por-anti-setup-youtube-preview.png)

## Measured Remote VM Specs (Google Antigravity)

Actual specs measured on a live Antigravity Remote Agent VM (Dec 2026):

| Component | Measured Value |
| --- | --- |
| OS | Ubuntu 24.04.5 LTS (`x86_64`, kernel `6.18.65`, headless) |
| CPU | 4 vCPUs — Intel Xeon @ 2.00 GHz (4 cores, 1 thread/core) |
| RAM | 15 GiB total (~14 GiB available) + 8.0 GiB swap |
| Storage (`/`) | 98 GB total (~85 GB free fresh, ~82 GB free after full setup) |
| GPU | None (CPU-only; no `nvidia-smi` or PCI GPU) |
| Download Speed | ~161 MB/s (~1.35 Gbps, measured from Cloudflare) |

*Note: Google does not guarantee identical hardware across every account or future rollout. Run `bash scripts/check_remote.sh` to confirm your own VM's specs.*

## How Antigravity Remote Compute Works

- **Same chat = persistent VM.** Everything installed stays intact when you close your laptop or switch to your phone and resume that conversation.
- **New chat = fresh VM.** Each conversation gets its own isolated environment; nothing is shared between chats.
- **Not a public web host.** There is no public IP, inbound ports are closed, and the VM pauses when idle. Never host live apps here — deploy to Vercel, Cloud Run, Firebase, or Supabase instead.
- **CPU-only.** Works well for builds, tests, Docker, Playwright QA, `ffmpeg`, and scripts. For GPU workloads (ML training, Whisper large, diffusion models), use Google Colab or a cloud GPU.
- **Built-in cost intuition:** Renting an equivalent 4 vCPU / 16 GB RAM VM 24/7 on Google Cloud (`e2-standard-4`), Hetzner, or DigitalOcean typically runs roughly $98–$126/month.

## Quick Start

```bash
git clone https://github.com/christpor/por-anti-setup.git
cd por-anti-setup

# 1. Read-only check (add --strict to exit 1 if anything is missing)
bash scripts/check_remote.sh

# 2. Preview every planned action with zero changes
bash scripts/bootstrap_remote.sh --dry-run

# 3. Install core only OR the full stack
bash scripts/bootstrap_remote.sh --core-only
bash scripts/bootstrap_remote.sh --full
```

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
| Core (`apt`) | `git`, `jq`, `ripgrep`, `fd-find`, `fzf`, `bat`, `gh`, `curl`, `unzip`, `build-essential` |
| Runtimes | `bun`, `uv`, `fnm` + Node LTS + `pnpm` (checks existing `rustc`/`cargo`) |
| QA / Media / DB | Playwright Chromium + deps, `ffmpeg`, `imagemagick`, `poppler-utils`, `tesseract-ocr`, `sqlite3`, `postgresql-client` (checks `docker`) |
| Cloud CLIs | `vercel`, `firebase-tools`, `supabase` (into `~/.bun/bin`; checks `gcloud`) |
| Lightweight Extras | `yt-dlp`, `espeak-ng`, `gitleaks`, `ast-grep`, `shellcheck`, `shfmt`, `pandoc`, `typst`, `marp-cli`, `duckdb`, `xh`, `hyperfine`, `entr` |

## What It Skips (On Purpose)

- Local video/image diffusion models, large Whisper/LLM weights, and Blender GPU renders (no GPU on the VM).
- Heavy compiler builds requiring 32 GB+ RAM.
- Any interactive login or token configuration.

## Fixes Built In

- Sets `BUN_INSTALL="$HOME/.bun"` so `bun add -g` never fails with `AccessDenied` on root-owned `/usr/local/bun`.
- Uses `DEBIAN_FRONTEND=noninteractive` so `apt` never hangs waiting for input.
- Skips already-installed tools so re-runs stay fast and clean.

## Security Rules

- Never paste API keys or tokens into chat.
- Connect GitHub and Google Cloud through Antigravity OAuth plugins.
- Pass Vercel or Supabase tokens via secure credential cards only when needed.
- Never commit `.env*` or `.private/` directories.

## Verification

Tested on Ubuntu 24.04.5 LTS:

- `bash -n scripts/*.sh` — pass
- `shellcheck scripts/*.sh` — 0 warnings
- `bash scripts/check_remote.sh --strict` — `ok=40 miss=0` (exit `0`)
- Stripped-PATH negative test — exit `1` (detects missing tools properly)
- `gitleaks dir .` — 0 leaks

## License

MIT — see [LICENSE](LICENSE).
