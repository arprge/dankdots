# dankdots

**niri on fedora / aerynOS with dux shell**

![niri](https://img.shields.io/badge/niri-b6c4ff?style=flat-square&labelColor=1e1f25&logo=niri&logoColor=e3e1e9)
![Dux Shell](.github/badges/dux-shell.svg)
![Fedora](https://img.shields.io/badge/Fedora-a4c9ff?style=flat-square&labelColor=1e1f25&logo=fedora&logoColor=e3e1e9)
![aerynOS](.github/badges/aerynos.svg)

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/9bd32c2a-b53a-4295-b13e-95ce42b254b8" />


<details>
<summary><b>Other screenshots</b></summary>
<br>

<img width="1920" height="1080" alt="screenshot_2026-11-15_22-49-02" src="https://github.com/user-attachments/assets/c4fce994-2ae4-46c2-9eff-497ec28b726d" />
<img width="1920" height="1080" alt="screenshot_2026-11-15_22-49-51" src="https://github.com/user-attachments/assets/ba1e4fd2-7b1c-4461-bda8-c45c429ef921" />
<img width="1920" height="1080" alt="screenshot_2026-11-29_18-14-49" src="https://github.com/user-attachments/assets/7adb1595-7fd8-4735-8b0f-7aac09b7f1cc" />
<img width="1915" height="1070" alt="screenshot_2026-11-28_12-54-41" src="https://github.com/user-attachments/assets/6c3ebb30-fcb7-4ea0-869d-1294e2c78d74" />

#### Starship prompt:
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/85941f10-70be-44ad-96eb-d799b2668999" />

</details>




## What's in it

Built on top of [niri](https://github.com/YaLTeR/niri) and [dux-shell](https://duxlabs.dev/), with my own configs and tweaks:

- **Custom Niri shaders & rules**: liquid-glass window open/close GLSL shaders, tuned blur and column proportions, and a dedicated Steam / Proton window ruleset
- **Dynamic rainbow focus-ring**: wallpaper-matched Niri `focus-ring` and `border` gradients (`dms/rainbow.kdl`) generated on theme changes via `matugen` (`niri-border-oklch.py`) using perceptual OKLCH math and a `35°–55°` analogous hue arc ([details](niri-oklch-border-changes.md))
- **Shell & theming extras**: tuned DMS layout and keybinds, `gruvboxMulti` theme, `materialPlayer` & `screenCaptureToolbar` plugins, `dfiles` as the XDG file-picker portal, Darkly Qt/GTK setup, and a custom `matugen` template for `micro`
- **Terminal & shell**: Kitty with cursor trail and powerline tabs, Zsh + customized Starship prompt, custom Fastfetch logo, Yazi with `smart-enter` plugin
- **Editors & media**: Fresh & Mitos (Helix fork) with matugen themes and custom syntax highlighting for dots, plus LazyVim (`nvim`), `micro`, `zed`, and `mpv` configured with `modernz`, `thumbfast`, and `mpv-anilist-updater`
- **Custom syntax highlighting for dotfiles**: a hand-written TextMate grammar (`fresh/.config/fresh/grammars/dotfiles.sublime-syntax`) and a Mitos tree-sitter query (`mitos/.config/mitos/runtime/queries/conf/highlights.scm`) colorize `.conf`/`.cfg`, `.env`, and other config-style files — comments, `[sections]`, keys/values, booleans, hex colors, numbers, keybinds, paths, and URLs — wired up via Fresh's `config.json` and Mitos's `languages.toml` (`conf`, `ini`, `hyprlang`)
- **Shared Proton for gaming**: optional `Proton-CachyOS Latest` installed once into Steam's `compatibilitytools.d` so both Steam and Lutris (via `umu`) share the same runner, with `.protonplus` metadata for ProtonPlus updates (prompted on normal install, automatic with `--me`)
- **Fonts & wallpapers**: `GoogleSansCode Nerd Font`, `JetBrains Mono Nerd Font`, and some wallpapers

## Install

On Fedora or aerynOS (auto-detected), clone and run `./install.sh` — it runs the official Dux shell installer (`install.duxlabs.dev`) if `dms` isn't installed yet, installs the companion CLI/desktop packages, links all configs and wallpapers (backing up any existing files to `~/.dotfiles-backup/`), and bootstraps Oh My Zsh, Nerd Fonts, and companion services:

```bash
git clone https://github.com/arprge/dankdots.git ~/dankdots
cd ~/dankdots
./install.sh
```

| Flag | Description |
|---|---|
| `./install.sh --dry-run` | preview every change without modifying anything |
| `./install.sh --me` | include personal `.gitconfig`, laptop display profile (`outputs.kdl`), and Lutris & ProtonPlus |
| `./install.sh zsh kitty niri` | install specific packages only |
| `./install.sh --sync` | pull live edits from `$HOME` back into the repo |
| `./install.sh --unlink` | remove symlinks and rendered files created by the installer |
| `./install.sh --uninstall` | unlink configs and restore the latest `~/.dotfiles-backup/` |

## Keys

| | |
|---|---|
| <kbd>Ctrl</kbd>+<kbd>Space</kbd> · <kbd>Alt</kbd>+<kbd>Space</kbd> | spotlight launcher · spotlight bar |
| <kbd>Super</kbd>+<kbd>T</kbd> | terminal (kitty) |
| <kbd>Ctrl</kbd>+<kbd>&#92;</kbd> · <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>&#92;</kbd> | yazi · dfiles file manager |
| <kbd>Super</kbd>+<kbd>O</kbd> · <kbd>Super</kbd>+<kbd>1</kbd>…<kbd>9</kbd> | overview · workspaces |
| <kbd>Super</kbd>+<kbd>Y</kbd> · <kbd>Super</kbd>+<kbd>,</kbd> | wallpapers · dux settings |
| <kbd>Super</kbd>+<kbd>N</kbd> · <kbd>Super</kbd>+<kbd>V</kbd> | notifications · clipboard |
| <kbd>Print</kbd> · <kbd>Super</kbd>+<kbd>Print</kbd> | screenshot · capture toolbar |
| <kbd>Super</kbd>+<kbd>Alt</kbd>+<kbd>L</kbd> · <kbd>Super</kbd>+<kbd>X</kbd> | lock screen · power menu |
| <kbd>Super</kbd>+<kbd>?</kbd> | keybind cheat sheet |

## Packages

`niri` · `dms` · `desktop` (`dsearch`, `dfiles`, `xdg-desktop-portal`) · `kitty` · `zsh` · `starship` · `mitos` / `nvim`· `fresh` / `micro` · `zed` · `yazi` · `fastfetch` · `btop` · `cava` · `mpv` · `matugen` · `theme` (GTK 3/4, Qt5ct/Qt6ct, Darkly) · `fonts` · `wallpapers` · `git` *(opt-in via `--me`)*

<sub>niri · dux shell · matugen · kitty · neovim · micro · yazi · adw-gtk3 · darkly · MIT license</sub>
