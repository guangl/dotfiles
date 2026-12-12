#!/usr/bin/env bash
# Restore from one checkout. Refuse conflicts before running the full bundle.
set -euo pipefail

# Preserve the curl | bash entry point without trusting the current directory.
if [[ -z "${BASH_SOURCE[0]:-}" ]]; then
  checkout="$HOME/.local/share/chezmoi"
  if [[ -e "$checkout" || -e "$HOME/.config/chezmoi/chezmoi.toml" ]]; then
    echo "Existing setup detected. Run dev-env restore from your active setup." >&2
    exit 1
  fi
  if [[ ! -d "$HOME/.local" ]]; then mkdir -m 700 "$HOME/.local"; fi
  mkdir -p "$HOME/.local/share"
  git clone https://github.com/guangl/dotfiles.git "$checkout"
  exec bash "$checkout/install.sh" </dev/tty
fi
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
if [[ ! -f "$SCRIPT_DIR/scripts/restore-home.sh" || ! -f "$SCRIPT_DIR/Brewfile" ]]; then
  echo "Run bash install.sh from a complete dotfiles checkout." >&2
  exit 1
fi

retry() {
  local description="$1"
  shift
  local max_attempts=3
  local delay_seconds=5
  local attempt=1
  while true; do
    if "$@"; then
      return 0
    fi
    if [[ ${attempt} -ge ${max_attempts} ]]; then
      echo "==> ${description} failed after ${max_attempts} attempts" >&2
      return 1
    fi
    echo "==> ${description} failed (attempt ${attempt}/${max_attempts}), retrying in ${delay_seconds}s..." >&2
    sleep "${delay_seconds}"
    attempt=$((attempt + 1))
  done
}

if ! command -v brew >/dev/null 2>&1; then
  echo "==> Installing Homebrew..."
  retry "Homebrew install" /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  else
    eval "$(/usr/local/bin/brew shellenv)"
  fi
fi

export PATH="$HOME/.local/bin:$PATH"
command -v chezmoi >/dev/null || brew install chezmoi
echo "==> Checking source and restoring missing configuration"
bash "$SCRIPT_DIR/scripts/restore-home.sh"

echo "==> Installing packages from this checkout"
retry "brew bundle install" brew bundle install --file="$SCRIPT_DIR/Brewfile"
retry "ya pkg install" ya pkg install

echo "==> Preparing Neovim's isolated SQL drivers"
env_dir="$HOME/.local/share/nvim/sql-bind"
if [[ ! -x "$env_dir/bin/python" ]]; then
  uv venv --python 3.13 "$env_dir"
fi
uv pip install --python "$env_dir/bin/python" duckdb 'psycopg[binary]>=3.2' oracledb 'sqlglot==30.40.0'

echo "==> Restoring Neovim plugins, language servers and parsers"
cd "$SCRIPT_DIR"
bash scripts/restore-plugins.sh
"$HOME/.local/bin/dev-env" doctor
echo "==> Done. Restart your terminal to pick up the new shell config."
