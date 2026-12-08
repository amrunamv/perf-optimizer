#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="perf-optimizer"
REPO_RAW_BASE="https://raw.githubusercontent.com/amrunamv/perf-optimizer/main"

MODE="global"
TARGET="auto"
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
    --target|-t)
      if [[ $# -lt 2 ]]; then
        echo "Error: --target requires a value (auto|all|agents|gemini|claude|codex|cursor)" >&2
        exit 1
      fi
      TARGET="$2"
      shift 2
      ;;
    --uninstall|-u)
      ACTION="uninstall"
      shift
      ;;
    --help|-h)
      cat <<'EOF'
Usage: install.sh [OPTIONS]

Universal installer for any AI coding agent / model (Antigravity, Gemini CLI,
Claude Code, Codex, Cursor, OpenCode, Windsurf, Cline, etc.).

Options:
  -g, --global             Install globally for the current user (default)
  -p, --project [DIR]      Install into a project directory (default: .)
  -t, --target PROVIDER    Target provider: auto (default), all, agents,
                           gemini, claude, codex, cursor
  -u, --uninstall          Remove perf-optimizer from target locations
  -h, --help               Show this help message
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

install_to_dir() {
  local dest="$1"
  mkdir -p "$dest/references" "$dest/scripts"
  if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/SKILL.md" ]]; then
    cp "$SCRIPT_DIR/SKILL.md" "$dest/SKILL.md"
    cp "$SCRIPT_DIR/references/before-after-patterns.md" "$dest/references/before-after-patterns.md"
    cp "$SCRIPT_DIR/scripts/perf-scan.sh" "$dest/scripts/perf-scan.sh"
  else
    if ! command -v curl >/dev/null 2>&1; then
      echo "Error: curl is required for remote installation." >&2
      exit 1
    fi
    curl -fsSL "$REPO_RAW_BASE/SKILL.md" -o "$dest/SKILL.md"
    curl -fsSL "$REPO_RAW_BASE/references/before-after-patterns.md" -o "$dest/references/before-after-patterns.md"
    curl -fsSL "$REPO_RAW_BASE/scripts/perf-scan.sh" -o "$dest/scripts/perf-scan.sh"
  fi
  chmod +x "$dest/scripts/perf-scan.sh"
  echo "[perf-optimizer] Installed: $dest"
}

remove_from_dir() {
  local dest="$1"
  if [[ -d "$dest" ]]; then
    rm -rf "$dest"
    echo "[perf-optimizer] Removed: $dest"
  fi
}

TARGETS=()

if [[ "$MODE" == "project" ]]; then
  ABS_PROJ="$(cd "$PROJECT_DIR" && pwd)"
  case "$TARGET" in
    auto|agents) TARGETS+=("$ABS_PROJ/.agents/skills/$SKILL_NAME") ;;
    claude)      TARGETS+=("$ABS_PROJ/.claude/skills/$SKILL_NAME") ;;
    codex)       TARGETS+=("$ABS_PROJ/.codex/skills/$SKILL_NAME") ;;
    cursor)      TARGETS+=("$ABS_PROJ/.cursor/skills/$SKILL_NAME") ;;
    gemini)      TARGETS+=("$ABS_PROJ/.gemini/skills/$SKILL_NAME") ;;
    all)
      TARGETS+=(
        "$ABS_PROJ/.agents/skills/$SKILL_NAME"
        "$ABS_PROJ/.claude/skills/$SKILL_NAME"
        "$ABS_PROJ/.codex/skills/$SKILL_NAME"
        "$ABS_PROJ/.cursor/skills/$SKILL_NAME"
      )
      ;;
    *)
      echo "Unknown target: $TARGET" >&2
      exit 1
      ;;
  esac
else
  case "$TARGET" in
    agents) TARGETS+=("${HOME}/.agents/skills/$SKILL_NAME") ;;
    gemini) TARGETS+=("${HOME}/.gemini/config/skills/$SKILL_NAME") ;;
    claude) TARGETS+=("${HOME}/.claude/skills/$SKILL_NAME") ;;
    codex)  TARGETS+=("${HOME}/.codex/skills/$SKILL_NAME") ;;
    cursor) TARGETS+=("${HOME}/.cursor/skills/$SKILL_NAME") ;;
    all)
      TARGETS+=(
        "${HOME}/.agents/skills/$SKILL_NAME"
        "${HOME}/.gemini/config/skills/$SKILL_NAME"
        "${HOME}/.claude/skills/$SKILL_NAME"
        "${HOME}/.codex/skills/$SKILL_NAME"
        "${HOME}/.cursor/skills/$SKILL_NAME"
      )
      ;;
    auto)
      TARGETS+=("${HOME}/.agents/skills/$SKILL_NAME")
      [[ -d "${HOME}/.gemini" ]] && TARGETS+=("${HOME}/.gemini/config/skills/$SKILL_NAME")
      [[ -d "${HOME}/.claude" ]] && TARGETS+=("${HOME}/.claude/skills/$SKILL_NAME")
      [[ -d "${HOME}/.codex" ]]  && TARGETS+=("${HOME}/.codex/skills/$SKILL_NAME")
      [[ -d "${HOME}/.cursor" ]] && TARGETS+=("${HOME}/.cursor/skills/$SKILL_NAME")
      ;;
    *)
      echo "Unknown target: $TARGET" >&2
      exit 1
      ;;
  esac
fi

for dir in "${TARGETS[@]}"; do
  if [[ "$ACTION" == "uninstall" ]]; then
    remove_from_dir "$dir"
  else
    install_to_dir "$dir"
  fi
done
