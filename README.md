# perf-optimizer

Universal, model-agnostic & provider-agnostic skill for full-stack performance, memory, payload, and bundle-size optimization (**Node.js/Express/PostgreSQL** & **Flutter/React/Vite**). Works with **Antigravity, Gemini CLI, Claude Code, Codex, Cursor, OpenCode, Windsurf, Cline**, and any Agent Skills-compatible AI model.

## Quick Install

### Auto-detect all installed AI agents (Global)
Installs to `~/.agents/skills/perf-optimizer` plus any detected `~/.gemini`, `~/.claude`, `~/.codex`, or `~/.cursor` directories:
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash
```

### Install for ALL providers globally
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash -s -- --target all
```

### Install for a specific provider (`gemini`, `claude`, `codex`, `cursor`, `agents`)
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash -s -- --target claude
```

### Project-specific (`.agents/skills/perf-optimizer` or `--target all`)
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash -s -- --project .
```

### Uninstall
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash -s -- --uninstall --target all
```

## Diagnostic Script

Run the built-in read-only scanner directly against any repository:
```bash
bash ~/.agents/skills/perf-optimizer/scripts/perf-scan.sh /path/to/repo
```
