#!/usr/bin/env bash
set -euo pipefail
# The first lazy.nvim bootstrap can rewrite its own revision before :Lazy restore.
# Run in a private config copy and supply the original lock again if needed.
parent="$HOME/.codex/task-archives/projects/$(date +%F)"
mkdir -p "$parent"
stage="$(mktemp -d "$parent/restore-plugins.XXXXXX")"
export XDG_CONFIG_HOME="$stage"
cp -R home/dot_config/nvim "$stage/nvim"
lock=home/dot_config/nvim/lazy-lock.json
nvim --headless -i NONE '+Lazy! restore' +qa!
if ! cmp -s "$lock" "$stage/nvim/lazy-lock.json"; then
  cp "$lock" "$stage/nvim/lazy-lock.json"
  nvim --headless -i NONE '+Lazy! restore' +qa!
fi
cmp "$lock" "$stage/nvim/lazy-lock.json"
nvim --headless -i NONE '+luafile scripts/restore-nvim.lua' +qa!
