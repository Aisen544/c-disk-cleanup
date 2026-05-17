# 🧹 C Drive Cleanup — AI Agent Skill

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows%2010%2F11-green.svg)](#)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE.svg)](#)

A cross-agent skill that lets AI coding assistants (Claude Code, Codex, Cursor, etc.) analyze and safely clean Windows C drive space. Designed as both a drop-in skill file and a standalone PowerShell toolkit.

## Why This Exists

C drive clutter is the #1 reason Windows machines slow down. AI agents are increasingly used for system maintenance, but they lack structured knowledge of Windows disk cleanup — what's safe to delete, what needs admin, and what should never be touched. This skill codifies that knowledge into auditable, explainable scripts.

## Quick Start

### For AI Agent Users

Tell your agent:

```
Run the C drive cleanup analysis at:
powershell -ExecutionPolicy Bypass -File analyze_c_disk.ps1
Then clean safe items with clean_c_disk.ps1.
```

### For Claude Code

```bash
# Install globally (available in all projects)
cp c-disk-cleanup.md ~/.claude/skills/

# Or install per-project
cp c-disk-cleanup.md .claude/skills/
```

Then type `/c-disk-cleanup` or say "clean my C drive".

### For Cursor

Drop `c-disk-cleanup.md` into `.cursor/rules/` as a rule file.

### For Windsurf / Codex / Other Agents

Upload the `.ps1` scripts and instruct the agent to run them. The scripts are self-contained with no dependencies.

## How It Works

```
analyze_c_disk.ps1          ──→  Scans 40+ directories, reports sizes
        │
        ▼
clean_c_disk.ps1            ──→  Safe cleanup (temp, caches, old versions)
        │
        ▼ (optional)
clean_c_disk_aggressive.ps1 ──→  Deep cleanup (Maven, drivers, package cache)
        │
        ▼ (manual, admin required)
admin_cleanup_guide.txt     ──→  DISM, pagefile, disk cleanup
```

## What's Scanned

| Category | Items |
|----------|-------|
| **System Temp** | `%TEMP%`, `C:\Windows\Temp`, Prefetch |
| **Windows System** | Update cache, Installer, WinSxS, Assembly |
| **Browsers** | Edge, Chrome cache |
| **Crash Reports** | Crash dumps, Windows Error Reports |
| **Dev Tools** | npm, pip, Yarn, Gradle, Maven, Cargo, NuGet caches |
| **IDEs** | JetBrains old versions, VS Code, Visual Studio cache |
| **Drivers** | NVIDIA, MyDrivers |
| **Chinese Apps** | QQ, WeChat, DingTalk image/video caches |
| **User** | Downloads, Desktop, Documents |
| **System Files** | pagefile.sys, hiberfil.sys, swapfile.sys |

## What Gets Cleaned

### Safe Cleanup (`clean_c_disk.ps1`)
No admin required. Typical recovery: **10–15 GB**.

- `%TEMP%` (preserves agent temp directories)
- `C:\Windows\Temp`
- Crash dumps
- Windows Update downloads
- Browser caches (Edge, Chrome)
- NVIDIA installer cache
- Yarn cache
- Maven SNAPSHOTs
- JetBrains old IDE versions (keeps latest)
- Gradle caches
- QQ/WeChat image/video caches (chat history preserved)

### Aggressive Cleanup (`clean_c_disk_aggressive.ps1`)
User confirmation required. Typical recovery: **5–8 GB**.

- MyDrivers driver backups
- Full Maven repository
- Aomei Backupper
- EDB (Windows Search index — will rebuild)
- Package Cache (keeps 3 most recent)
- Recovery partition
- Performance logs

### Admin Required (manual)
Instructions in `admin_cleanup_guide.txt`. Typical recovery: **10–15 GB**.

- DISM WinSxS component cleanup
- Windows Disk Cleanup (system files)
- Reduce/move pagefile.sys
- Disable hibernation

## Safety Guarantees

| Rule | Enforcement |
|------|-------------|
| Analysis is read-only | `analyze_c_disk.ps1` has zero `Remove-Item` calls |
| Never touch system files | All scripts skip `System32`, `WinSxS`, `Installer` |
| Preserve agent workspaces | Claude/Codex/Cursor temp dirs excluded from cleanup |
| Chat history safe | Only image/video caches deleted, databases untouched |
| Auditable | All scripts are <300 lines, human-readable PowerShell |

## File Structure

```
c-disk-cleanup/
├── README.md                     ← This file
├── LICENSE                       ← MIT
├── .gitignore
├── c-disk-cleanup.md             ← Claude Code skill definition
├── analyze_c_disk.ps1            ← Read-only analysis (40+ directories)
├── clean_c_disk.ps1              ← Safe automated cleanup
├── clean_c_disk_aggressive.ps1   ← Deep cleanup with confirmation
└── admin_cleanup_guide.txt       ← Manual admin-required steps
```

## Requirements

- **Windows 10 or 11**
- **PowerShell 5.1+** (pre-installed on all Windows 10/11)
- No third-party dependencies
- Admin privileges only needed for DISM/pagefile steps

## Real-World Results

Tested on a heavily-used Windows 11 development machine (200 GB C drive):

| Stage | Action | Freed |
|-------|--------|-------|
| Analysis | Scanned 40+ locations | — |
| Safe cleanup | Temp files, caches, old JetBrains | 11.5 GB |
| Deep cleanup | MyDrivers, Maven, QQ, EDB | 3.4 GB |
| **Total** | | **14.9 GB** |

C drive usage dropped from 94% to 85%.

## Contributing

PRs welcome for:
- Additional cache directories (especially for popular Chinese/enterprise software)
- Linux/macOS equivalents
- Support for more AI agent formats

## License

MIT — use it, fork it, ship it with your agent.

---

*Built because Claude kept getting confused about what's safe to delete on Windows.*
