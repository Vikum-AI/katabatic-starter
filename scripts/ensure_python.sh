#!/usr/bin/env bash
# Find Python 3.11 or install it (macOS / Linux / Git Bash on Windows).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

log() { printf '%s\n' "$*"; }
err() { printf 'ERROR: %s\n' "$*" >&2; }

is_py311() {
  "$@" -c 'import sys; raise SystemExit(0 if sys.version_info[:2]==(3,11) else 1)' 2>/dev/null
}

# Sets PY_CMD array to a working Python 3.11 invocation.
find_python311() {
  PY_CMD=()
  local c
  for c in python3.11 python311 python3 python; do
    if command -v "$c" >/dev/null 2>&1 && is_py311 "$c"; then
      PY_CMD=("$c")
      return 0
    fi
  done
  if command -v py >/dev/null 2>&1 && is_py311 py -3.11; then
    PY_CMD=(py -3.11)
    return 0
  fi
  return 1
}

install_uv() {
  if command -v uv >/dev/null 2>&1; then
    return 0
  fi
  log "Installing uv (portable Python bootstrap)..."
  if command -v curl >/dev/null 2>&1; then
    curl -LsSf https://astral.sh/uv/install.sh | sh
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- https://astral.sh/uv/install.sh | sh
  else
    err "Need curl or wget to install uv."
    exit 1
  fi
  export PATH="${HOME}/.local/bin:${PATH}"
}

install_python_uv() {
  install_uv
  log "Installing Python 3.11 via uv..."
  uv python install 3.11
  local py
  py="$(uv python find 3.11)"
  PY_CMD=("$py")
}

install_python_macos() {
  if command -v brew >/dev/null 2>&1; then
    log "Installing Python 3.11 with Homebrew..."
    brew install python@3.11
    local prefix
    prefix="$(brew --prefix python@3.11 2>/dev/null || true)"
    if [[ -n "$prefix" && -x "$prefix/bin/python3.11" ]]; then
      PY_CMD=("$prefix/bin/python3.11")
      return 0
    fi
    if [[ -n "$prefix" && -x "$prefix/bin/python3" ]] && is_py311 "$prefix/bin/python3"; then
      PY_CMD=("$prefix/bin/python3")
      return 0
    fi
  fi
  install_python_uv
}

run_sudo() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    return 1
  fi
}

install_python_linux() {
  if command -v apt-get >/dev/null 2>&1; then
    log "Installing Python 3.11 with apt (may prompt for sudo)..."
    run_sudo apt-get update -qq || true
    run_sudo apt-get install -y python3.11 python3.11-venv python3.11-dev || true
    if command -v python3.11 >/dev/null 2>&1 && is_py311 python3.11; then
      PY_CMD=(python3.11)
      return 0
    fi
  fi
  if command -v dnf >/dev/null 2>&1; then
    log "Installing Python 3.11 with dnf..."
    run_sudo dnf install -y python3.11 || true
    if command -v python3.11 >/dev/null 2>&1 && is_py311 python3.11; then
      PY_CMD=(python3.11)
      return 0
    fi
  fi
  if command -v yum >/dev/null 2>&1; then
    log "Installing Python 3.11 with yum..."
    run_sudo yum install -y python3.11 || true
    if command -v python3.11 >/dev/null 2>&1 && is_py311 python3.11; then
      PY_CMD=(python3.11)
      return 0
    fi
  fi
  if command -v pacman >/dev/null 2>&1; then
    log "Installing Python 3.11 with pacman..."
    run_sudo pacman -S --noconfirm python311 || true
    for c in python311 python3.11; do
      if command -v "$c" >/dev/null 2>&1 && is_py311 "$c"; then
        PY_CMD=("$c")
        return 0
      fi
    done
  fi
  if command -v apk >/dev/null 2>&1; then
    log "Installing Python 3.11 with apk..."
    run_sudo apk add --no-cache python3.11 py3.11-pip || true
    if command -v python3.11 >/dev/null 2>&1 && is_py311 python3.11; then
      PY_CMD=(python3.11)
      return 0
    fi
  fi
  if command -v zypper >/dev/null 2>&1; then
    log "Installing Python 3.11 with zypper..."
    run_sudo zypper install -y python311 || true
    if command -v python3.11 >/dev/null 2>&1 && is_py311 python3.11; then
      PY_CMD=(python3.11)
      return 0
    fi
  fi
  install_python_uv
}

install_python() {
  local os
  os="$(uname -s 2>/dev/null || echo unknown)"
  case "$os" in
    Darwin) install_python_macos ;;
    Linux) install_python_linux ;;
    MINGW*|MSYS*|CYGWIN*)
      if command -v powershell.exe >/dev/null 2>&1; then
        powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ROOT/scripts/setup.ps1" -EnsurePythonOnly
        find_python311 && return 0
      fi
      install_python_uv
      ;;
    *) install_python_uv ;;
  esac
}

run_clean() {
  if command -v python3 >/dev/null 2>&1; then
    python3 "$ROOT/scripts/setup.py" --clean
  elif command -v python >/dev/null 2>&1; then
    python "$ROOT/scripts/setup.py" --clean
  else
    rm -rf "$ROOT/.venv"
    log "Removed .venv"
  fi
}

main() {
  if [[ "${1:-}" == "--clean" || "${1:-}" == "clean" ]]; then
    run_clean
    exit 0
  fi

  if find_python311; then
    log "Found Python 3.11: ${PY_CMD[*]}"
  else
    log "Python 3.11 not found; installing..."
    install_python
    if ! find_python311; then
      err "Python 3.11 still not available after install."
      err "Restart your terminal and run: make setup"
      exit 1
    fi
    log "Installed Python 3.11: ${PY_CMD[*]}"
  fi

  "${PY_CMD[@]}" "$ROOT/scripts/setup.py" "$@"
}

main "$@"
