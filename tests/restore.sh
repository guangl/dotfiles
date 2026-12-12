#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
parent="$HOME/.codex/task-archives/projects/$(date +%F)"
mkdir -p "$parent"
export HOME="$(mktemp -d "$parent/restore-test.XXXXXX")"
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME XDG_STATE_HOME
chezmoi -S "$PWD" init --no-tty --promptString 'Hostname role (e.g. macbook_air, work_pc)=test' --promptString 'Email=test@example.com'
cp "$HOME/.config/chezmoi/chezmoi.toml" "$HOME/original"
bash scripts/restore-home.sh > "$HOME/apply.log"
cmp "$HOME/original" "$HOME/.config/chezmoi/chezmoi.toml"
diff -qr home/dot_config/nvim "$HOME/.config/nvim"
test -x "$HOME/.local/bin/dev-env"
bash scripts/restore-home.sh
echo '-- local edit' >> "$HOME/.config/nvim/init.lua"
mv "$HOME/.zshrc" "$HOME/saved"
if bash scripts/restore-home.sh; then exit 1; fi
grep -q 'local edit' "$HOME/.config/nvim/init.lua"
test ! -e "$HOME/.zshrc"
cp home/dot_config/nvim/init.lua "$HOME/.config/nvim/init.lua"
bash scripts/restore-home.sh
cmp "$HOME/saved" "$HOME/.zshrc"
mkdir -p "$HOME/.config/nvim/after/ftplugin"
touch "$HOME/.config/nvim/after/ftplugin/sql.lua"
if bash scripts/restore-home.sh; then exit 1; fi
echo "Restore and conflict protection passed in $HOME"
