# dankdots

**niri on fedora / aerynOS with dux shell**

![niri](.github/badges/niri.svg?v=3)
![Dux Shell](.github/badges/dux-shell.svg?v=2)
![Fedora](https://img.shields.io/badge/Fedora-a4c9ff?style=flat-square&labelColor=233b5c&logo=fedora&logoColor=e8f1ff)
![aerynOS](.github/badges/aerynos.svg?v=3)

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




## List

| | |
|---|---|
| **WM** | [niri](https://github.com/YaLTeR/niri) (+ [dux-shell](https://duxlabs.dev/)) — custom open/close GLSL shaders, blur & column tweaks, Steam/Proton rules, wallpaper-matched focus-ring ([details](niri-oklch-border-changes.md)) |
| **Shell** | `zsh` (Oh My Zsh, `eza`, `bat`, `zoxide`, `y` yazi wrapper) + custom `starship` prompt with per-directory icons |
| **Terminal** | `kitty` (cursor trail, powerline tabs), `fastfetch` (custom ASCII logo), `btop`, `cava` |
| **Theming** | custom `matugen` templates (`niri` focus-ring, `fresh`, `mitos`, `micro`) |
| **Editors** | `mitos` (Helix fork) & `fresh` (both with `matugen` themes + custom `.conf`/`.cfg`/`.env` syntax highlighting), LazyVim (`nvim`), `micro`, `zed` |
| **File Manager** | `yazi` (`smart-enter`) with extra nerd fonting, `dfiles` |
| **Media** | `mpv` (`modernz`, `thumbfast`, `mpv-anilist-updater`) |
| **Gaming** | optional single `Proton-CachyOS` install shared between Steam & Lutris (`umu` / ProtonPlus) |
| **Fonts** | `GoogleSansCode Nerd Font`, `JetBrains Mono Nerd Font` (+ wallpapers) |

## Install

On Fedora or aerynOS (auto-detected), clone and run `./install.sh` — it runs the official Dux installer (`install.duxlabs.dev`, which natively supports both Fedora and aerynOS) if `dms` isn't installed yet, installs the companion CLI packages, links all configs and wallpapers (backing up any existing files to `~/.dotfiles-backup/`), and bootstraps Oh My Zsh and Nerd Fonts:

```bash
git clone https://github.com/arprge/dankdots.git ~/dankdots
cd ~/dankdots
./install.sh
```

| Flag | Description |
|---|---|
| `./install.sh --dry-run` | preview every change without modifying anything |
| `./install.sh --me` | include personal `.gitconfig`, `dsearch` low-CPU override, `mimeapps.list`, laptop display profile (`outputs.kdl`), Lutris & ProtonPlus, and `moss-extra-packages` on aerynOS |
| `./install.sh zsh kitty niri` | install specific packages only |
| `./install.sh --sync` | pull live edits from `$HOME` back into the repo |
| `./install.sh --unlink` | remove symlinks and rendered files created by the installer |
| `./install.sh --uninstall` | unlink configs and restore the latest `~/.dotfiles-backup/` |

## Keys

| | |
|---|---|
| <kbd>Ctrl</kbd>+<kbd>Space</kbd> · <kbd>Alt</kbd>+<kbd>Space</kbd> | spotlight launcher · spotlight bar |
| <kbd>Mod</kbd>+<kbd>T</kbd> | terminal (kitty) |
| <kbd>Ctrl</kbd>+<kbd>&#92;</kbd> · <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>&#92;</kbd> | yazi · dfiles file manager |
| <kbd>Mod</kbd>+<kbd>O</kbd> · <kbd>Mod</kbd>+<kbd>1</kbd>…<kbd>9</kbd> | overview · workspaces |
| <kbd>Mod</kbd>+<kbd>Y</kbd> · <kbd>Mod</kbd>+<kbd>,</kbd> | wallpapers · dux settings |
| <kbd>Mod</kbd>+<kbd>N</kbd> · <kbd>Mod</kbd>+<kbd>V</kbd> | notifications · clipboard |
| <kbd>Print</kbd> · <kbd>Mod</kbd>+<kbd>Print</kbd> | screenshot · capture toolbar |
| <kbd>Mod</kbd>+<kbd>Alt</kbd>+<kbd>L</kbd> · <kbd>Mod</kbd>+<kbd>X</kbd> | lock screen · power menu |
| <kbd>Mod</kbd>+<kbd>?</kbd> | keybind cheat sheet |

## Packages

`niri` · `dms` · `desktop` (`dsearch`, `dfiles`, `xdg-desktop-portal`) · `kitty` · `zsh` · `starship` · `mitos` / `nvim`· `fresh` / `micro` · `zed` · `yazi` · `fastfetch` · `btop` · `cava` · `mpv` · `matugen` · `theme` (GTK 3/4, Qt5ct/Qt6ct, Darkly) · `fonts` · `wallpapers` · `git` *(opt-in via `--me`)*

<sub>niri · dux shell · matugen · kitty · neovim · micro · yazi · adw-gtk3 · darkly · MIT license</sub>
