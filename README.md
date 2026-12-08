# perf-optimizer

Full-stack performance, memory, payload, and bundle-size optimization skill for **Node.js/Express/PostgreSQL** backends and **Flutter/Web** frontends, featuring automated diagnostic scanning (`scripts/perf-scan.sh`), Before-vs-After comparison matrices, and benchmark reporting.

## Quick Install

### Global (all projects, `~/.gemini/config/skills/perf-optimizer`)
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash
```

### Project-specific (`.agents/skills/perf-optimizer`)
```bash
curl -fsSL https://raw.githubusercontent.com/amrunamv/perf-optimizer/main/install.sh | bash -s -- --project .
```

### Local clone
```bash
git clone https://github.com/amrunamv/perf-optimizer.git
cd perf-optimizer
bash install.sh --global
```

### Uninstall
```bash
bash install.sh --uninstall
```

## Diagnostic Script

Run the built-in read-only scanner directly against any repository:
```bash
bash ~/.gemini/config/skills/perf-optimizer/scripts/perf-scan.sh /path/to/repo
```
