# dotfiles

Portable shell, terminal, editor and CLI settings, plus software installation
lists for macOS and Windows. Managed with [chezmoi](https://www.chezmoi.io/).

The macOS package inventory was refreshed from the MacBook Air on 2026-11-09.
Managed files are synced with
[`scripts/sync_home.py`](./scripts/sync_home.py).

## Layout

```
.chezmoiroot                 # "home" — the chezmoi source directory
home/                        # everything that lands in $HOME
  .chezmoi.toml.tmpl         # prompts for hostname_role / email on init
  .chezmoiignore             # platform-specific exclusions (Windows/macOS)
  dot_zshrc, dot_config/…    # chezmoi source names
scripts/sync_home.py         # reproducible capture from a live machine
Brewfile, packages.csv       # macOS inventory and Windows package mapping
install.sh, install.ps1      # one-shot bootstrap
```

Source files use chezmoi naming: a leading `.` in the name is written as
`dot_`, so `home/dot_zshrc` becomes `~/.zshrc` and `home/dot_config/ghostty`
becomes `~/.config/ghostty`. Files that are `0600` on the machine keep that
mode through the `private_` prefix (`home/dot_config/private_atuin/private_config.toml`
→ `~/.config/atuin/config.toml`).

## What is captured

| Area | Source paths | Lands at |
| --- | --- | --- |
| Shell | `dot_zshrc`, `dot_zprofile`, `dot_profile`, `dot_zimrc`, `private_dot_local/share/zsh/site-functions/_dm` | `~/.zshrc`, `~/.zprofile`, `~/.profile`, `~/.zimrc`, `~/.local/share/zsh/site-functions/_dm` |
| Prompt / terminal | `dot_config/starship`, `dot_config/zellij`, `dot_config/ghostty` | `~/.config/{starship,zellij,ghostty}` |
| Kitty trial | `dot_config/kitty`, `dot_config/starship/kitty.toml`, `dot_config/fastfetch` | matching paths under `~/.config` |
| Shell history | `dot_config/private_atuin/private_config.toml` | `~/.config/atuin/config.toml` (0600) |
| Neovim | [Personal Lua configuration](home/dot_config/nvim/README.md) | `~/.config/nvim` |
| Yazi | `dot_config/yazi/{yazi.toml,theme.toml,init.lua,package.toml}` | `~/.config/yazi/` |
| Git | `dot_gitconfig`, `dot_config/git/ignore`, `dot_config/jgit/config`, `dot_config/gh/private_config.yml` | `~/.gitconfig`, `~/.config/{git,jgit,gh}` |
| Containers / runtimes | `dot_docker/private_config.json`, `dot_rustup/settings.toml` | `~/.docker/config.json` (0600), `~/.rustup/settings.toml` |
| Small tools | `dot_config/mimocode` | matching paths under `~/.config` |
| Packages | `Brewfile`, `packages.csv`, `install.sh`, `install.ps1` | package managers |
| Windows | `Documents/PowerShell/Microsoft.PowerShell_profile.ps1` | PowerShell profile |

Claude, DSH, SSH, CodeWhale, Codex, shared agent skills (`~/.agents`),
espanso, fish, and billion-context are no longer captured or managed. Their
existing HOME directories are left intact.
Repository documentation lives outside `home/` and is never installed into HOME.

## Secrets and exclusions

**This repository is public.** Credential material is never committed:

- not captured at all: private SSH keys, `~/.config/gh/hosts.yml`,
  `~/.codex/auth.json`, `~/.dsh/.credentials.yaml`, `.config/op` and 1Password
  data, `~/.claude.json` and its backups, shell history (`.zsh_history`,
  `.bash_history`, `.viminfo`), caches, `node_modules`, VS Code extension
  binaries, the bulk of `~/Library/Preferences`, and the parts of
  `~/Library/Application Support` that are state rather than configuration
  (browser profiles, Alfred's 35 MB preferences bundle, IDE caches, SQLite
  session databases).
- redacted in place: anything matching a known token shape (`wrk-`, `sk-`,
  `github_pat_`, `gh[pousr]_`, `AKIA…`, `xox[baprs]-`) is replaced with
  `REDACTED` before it is written.

After applying on a new machine, put real values back locally (or export them
from your shell environment); re-running the capture script redacts them again.

## Re-sync from a live machine

```sh
python3 scripts/sync_home.py --dry-run   # show what would change
python3 scripts/sync_home.py             # copy + redact into home/
git diff                                 # review before committing
```

The manifest lives at the top of [`scripts/sync_home.py`](./scripts/sync_home.py);
add a path there when you start configuring something new.

## Apply

```sh
chezmoi init https://github.com/guangl/dotfiles.git
chezmoi diff
chezmoi apply
```

## One-shot bootstrap (new machine)

Installs the package manager, every package, and applies the dotfiles in one go.

macOS (installs Homebrew if missing, then `brew bundle install` from
[`Brewfile`](./Brewfile) — formulae, casks, VS Code extensions, and selected Cargo, uv and npm tools):

```sh
curl -fsSL https://raw.githubusercontent.com/guangl/dotfiles/main/install.sh | bash
```

Windows (PowerShell, installs [scoop](https://scoop.sh/) for CLI and GUI apps
and uses `winget` as a fallback — the package list lives in `$ScoopApps` /
`$WingetApps` in [`install.ps1`](./install.ps1)):

```powershell
irm https://raw.githubusercontent.com/guangl/dotfiles/main/install.ps1 | iex
```

On first run, `chezmoi init` prompts for `hostname_role` and `email`.

## macOS recovery and diagnostics

Run `bash install.sh` in the checkout you intend to keep. The first initialization
records this checkout in the private chezmoi config. Keep it available. To leave
machine-owned targets alone, set `localExcludes` under `[data]` in that config,
for example `localExcludes = [".docker/config.json", ".rustup/settings.toml"]`.
The capture script does not copy the chezmoi config back into Git.

| Command | Effect |
| --- | --- |
| `dev-env doctor` | Verify managed targets, Rust tools, plugin directories, LSP executables, parsers, GB18030 and SQL driver imports. Reports missing optional dm-lsp separately. |
| `dev-env restore` | Run the active checkout's installer. Fills missing targets, installs the Brewfile including apps, restores Yazi and Neovim tools and SQL drivers, then runs diagnostics. |
| `bash scripts/restore-home.sh` | Restore missing managed files only. Stops on existing differences, a different checkout or legacy AstroNvim files. |
| `dev-env startup` | Record Neovim startup stages and benchmark headless startup with Hyperfine. |
| `dev-env bench ./target/release/my-app --help` | Run one warmup and five measurements. Use only repeatable commands without side effects. |
| `dev-env profile ./target/release/my-app` | Run once. Measure wall time, user and system CPU time and peak RSS. Sample the launched process for up to five seconds. |
| `dev-env flamegraph ./target/release/my-app` | Profile once and open the SVG in Safari as soon as sampling finishes. |
| `dev-env rust-flamegraph -- --input data.csv` | Build the selected Cargo binary with release optimizations and debug symbols, then run it once with the supplied arguments and open the graph. |

Build Rust binaries with `CARGO_PROFILE_RELEASE_DEBUG=1 cargo build --release`
for useful symbols. Profile the executable directly. The SVG shows sampled
thread stacks including waiting time. Very short runs may only yield a summary.
Reports go under `~/.codex/task-archives/projects/YYYY-MM-DD/dev-perf.*`.
Command arguments can appear in reports. Keep credentials out of arguments.

The GNU iconv launcher targets Apple Silicon with Homebrew in /opt/homebrew.
Database credentials and custom dm-lsp binaries remain local. Run
`bash tests/restore.sh` to exercise the restore guard with a disposable HOME.

## Platform support

- **macOS**: full setup — zsh + zim, ghostty, and the CLI toolchain.
- **Windows** (native PowerShell, no WSL): starship, atuin, zellij and
  the eza alias via the PowerShell profile. zsh/zim, ghostty, jgit, Yazi's
  standalone configuration and `~/.local` are skipped by
  [`home/.chezmoiignore`](./home/.chezmoiignore).

## Yazi and Neovim on macOS

- Ghostty, Zellij, Starship and Neovim share the Catppuccin Mocha palette. Yazi uses lavender borders, yellow focus and a modification-time column.
- After applying with chezmoi, run `ya pkg install` to install Yazi's pinned rounded-border plugin. The macOS bootstrap runs this automatically.
- Run Yazi in Kitty or directly in Ghostty for native image previews. Chafa provides character-based previews in terminals without graphics support. [Yazi image preview guide](https://yazi-rs.github.io/docs/image-preview/)
- In zsh, run `y` to browse and press `q` to return to the shell in the last directory.
- In standalone Yazi, `Enter` on a text file opens it in Neovim.
- In Neovim, press `<Space>fy` to reveal the current file in Yazi or `<Space>fd` to browse the working directory.

### Neovim

From the repository root, preview and apply only the Neovim configuration.

```sh
chezmoi -S "$PWD" diff ~/.config/nvim
chezmoi -S "$PWD" apply ~/.config/nvim
```

When migrating from AstroNvim, back up and move the old configuration directory
aside before applying. Otherwise unmanaged files such as `after/ftplugin/sql.lua`
can still load. Plugins use a separate `lazy-personal` directory.

Press `Space` for the Chinese shortcut menu or `<Space>?` to search.
See the [setup and test instructions](home/dot_config/nvim/README.md)
and [keymap changes](home/dot_config/nvim/KEYMAPS.md).

## Kitty on macOS

Open Kitty from Applications to start maximized with Maple Mono NF CN
and its own Starship prompt. Kitty quits when its last window closes. It starts
directly in zsh, so running `y` there uses Kitty's native graphics
protocol. To display the system panel on demand, run
`fastfetch --config ~/.config/fastfetch/kitty.jsonc`.

For Alfred's terminal commands and Open Terminal Here action, paste
`~/.config/kitty/alfred-terminal.applescript` into the Custom script field under
Features → Terminal / Shell.

## Requirements

### macOS

- [Homebrew](https://brew.sh/)
- `zimfw` (`brew install zimfw`)
- `eza`, `starship`, `atuin`, `zellij`, `ghostty`, `neovim`, `yazi`

### Windows

- [winget](https://learn.microsoft.com/windows/package-manager/winget/) or
  [scoop](https://scoop.sh/)
- `eza`, `starship`, `atuin`, `zellij`, `espanso`, `neovim`

## 配置取舍

- **chezmoi 与显式清单**。同一份仓库可以按平台应用配置，采集脚本只读取明确列出的 HOME 路径。临时诊断脚本、账户状态和历史记录适合留在本机。Docker 和 Rustup 的已有配置会在本机文件缺失时保留，避免用一台机器的状态覆盖其他机器的配置。
- **终端分层**。Zim 管理 zsh 模块，Starship 提供提示符，Atuin 管理历史，Ghostty 和 Zellij 分别负责终端界面和会话。Windows 的 PowerShell 可以复用 Starship、Atuin 和 Zellij。
- **软件清单按平台维护**。`Brewfile` 以 MacBook Air 的当前安装记录为基线，方便重建开发环境。引导清单省略了带本机显式信任设置的 QLStephenSwift。`packages.csv` 的 Scoop 列驱动 Windows 安装，应用是否出现在当前 Mac 上不决定它是否应从 Windows 清单移除。

## 配置报告

在线报告列出配置用途、软件清单和对应的仓库文件。[查看配置报告](https://guangl.github.io/dotfiles/)

推送到 `main` 后，GitHub Actions 会生成报告并发布到 GitHub Pages。
也可以在 **Actions → Publish configuration report** 中手动运行。

在本地生成报告：

```sh
python3 scripts/render_config_report.py /tmp/dotfiles-report/index.html
```
