#!/usr/bin/env bash
# Only fill missing entries. Never update existing files behind the user's back.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd -P)"
if [[ ! -e "${XDG_CONFIG_HOME:-$HOME/.config}/chezmoi/chezmoi.toml" ]]; then
  chezmoi -S "$root" init
fi
source_dir="$(chezmoi source-path)"
if [[ ! "$source_dir" -ef "$root/home" ]]; then
  echo "Active source is $source_dir. Run the installer from that checkout." >&2
  exit 1
fi
nvim_dir="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
if [[ -L "$nvim_dir" || -e "$nvim_dir/after/ftplugin/sql.lua" || -e "$nvim_dir/lua/lazy_setup.lua" ]]; then
  echo "Back up and move the previous Neovim configuration first." >&2
  exit 1
fi
changes="$(chezmoi status)"
if [[ -n "$changes" ]]; then
  printf '%s\n' "$changes"
  if grep -qv '^[ D]A ' <<< "$changes"; then
    echo 'Existing targets differ. Inspect chezmoi diff before restoring.' >&2
    exit 1
  fi
  if grep -q '^DA ' <<< "$changes"; then
    # A deleted target conflicts with its old state. Recheck against an empty
    # history, keeping conflict detection enabled for existing files.
    parent="$HOME/.codex/task-archives/projects/$(date +%F)"
    mkdir -p "$parent"
    state_dir="$(mktemp -d "$parent/restore-state.XXXXXX")"
    chezmoi --persistent-state "$state_dir/state" apply --error-on-conflict --no-tty
  else
    chezmoi apply --error-on-conflict --no-tty
  fi
fi
chezmoi verify
