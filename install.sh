#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="perf-optimizer"
REPO_RAW_BASE="https://raw.githubusercontent.com/amrunamv/perf-optimizer/main"

MODE="global"
PROJECT_DIR="."
ACTION="install"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --global|-g)
      MODE="global"
      shift
      ;;
    --project|-p)
      MODE="project"
      if [[ $# -gt 1 && ! "$2" =~ ^- ]]; then
        PROJECT_DIR="$2"
        shift 2
      else
        shift
      fi
      ;;
    --uninstall|-u)
      ACTION="uninstall"
      shift
      ;;
    --help|-h)
      cat <<'EOF'
Usage: install.sh [OPTIONS]

Options:
  -g, --global           Install to ~/.gemini/config/skills/perf-optimizer (default)
  -p, --project [DIR]    Install to <DIR>/.agents/skills/perf-optimizer
  -u, --uninstall        Remove perf-optimizer from the target location
  -h, --help             Show this help message
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" == "global" ]]; then
  TARGET_DIR="${HOME}/.gemini/config/skills/${SKILL_NAME}"
else
  TARGET_DIR="$(cd "$PROJECT_DIR" && pwd)/.agents/skills/${SKILL_NAME}"
fi

if [[ "$ACTION" == "uninstall" ]]; then
  if [[ -d "$TARGET_DIR" ]]; then
    rm -rf "$TARGET_DIR"
    echo "[perf-optimizer] Removed: $TARGET_DIR"
  else
    echo "[perf-optimizer] Not installed at: $TARGET_DIR"
  fi
  exit 0
fi

mkdir -p "$TARGET_DIR/references" "$TARGET_DIR/scripts"

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/SKILL.md" ]]; then
  cp "$SCRIPT_DIR/SKILL.md" "$TARGET_DIR/SKILL.md"
  cp "$SCRIPT_DIR/references/before-after-patterns.md" "$TARGET_DIR/references/before-after-patterns.md"
  cp "$SCRIPT_DIR/scripts/perf-scan.sh" "$TARGET_DIR/scripts/perf-scan.sh"
else
  if ! command -v curl >/dev/null 2>&1; then
    echo "Error: curl is required for remote installation." >&2
    exit 1
  fi
  curl -fsSL "$REPO_RAW_BASE/SKILL.md" -o "$TARGET_DIR/SKILL.md"
  curl -fsSL "$REPO_RAW_BASE/references/before-after-patterns.md" -o "$TARGET_DIR/references/before-after-patterns.md"
  curl -fsSL "$REPO_RAW_BASE/scripts/perf-scan.sh" -o "$TARGET_DIR/scripts/perf-scan.sh"
fi

chmod +x "$TARGET_DIR/scripts/perf-scan.sh"

echo "[perf-optimizer] Installed successfully to: $TARGET_DIR"
echo "  - SKILL.md"
echo "  - references/before-after-patterns.md"
echo "  - scripts/perf-scan.sh"
