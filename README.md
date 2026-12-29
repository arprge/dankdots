# dankdots

**umbriel on Arch / Fedora / aerynOS with dux shell**

![umbriel](.github/badges/umbriel.svg?v=1)
![Dux Shell](.github/badges/dux-shell.svg?v=2)
![Arch Linux](https://img.shields.io/badge/Arch%20Linux-a4d2f4?style=flat-square&labelColor=1d364a&logo=archlinux&logoColor=e8f4ff)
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
| **WM** | `umbriel` (+ [dux-shell](https://duxlabs.dev/)) — modular config, `oklch-border` & melt/unmelt/lens-fall GLSL effects, blur & window rules (`niri` archived under `archive/niri`) |
| **Shell** | `zsh` (`sheldon`, `atuin`, `fzf-tab`, `zoxide`, `eza`, `bat`, `y` yazi wrapper) + custom `starship` prompt with per-directory icons |
| **Terminal** | `kitty` (cursor trail, powerline tabs, dynamic `transparent_background_colors`), `fastfetch`, `btop`, `cava` (GLSL shaders), `qman`, `glow`, `lazygit` |
| **Theming** | custom `matugen` templates (`umbriel`, `kitty`, `mitos` matugen/choco variants, `micro`, `qman`, `glow`) |
| **Editors** | `mitos` (Helix fork, `Space m` 50/50 `glow` preview) & `fresh`, `micro` (with `matugen` + `warm-stone` themes), `zed`, LazyVim (`archive/nvim`) |
| **File Manager** | `yazi` (`smart-enter`) with extra nerd fonting, `dfiles` |
| **Media** | `mpv` (`modernz`, `thumbfast`, `mpv-anilist-updater`) |
| **Gaming** | single system-wide `proton-cachyos-slr` (`/usr/share/steam/compatibilitytools.d/`, shared by Steam, Heronite & Lutris via `--proton` / `--me`) |
| **Fonts** | `GoogleSansCode Nerd Font`, `JetBrains Mono Nerd Font` (+ wallpapers) |

## Install

```bash
git clone https://github.com/arprge/dankdots.git ~/dankdots
cd ~/dankdots

./installation/install-arch.sh # Arch / CachyOS (pacman + AUR, installs umbriel + dux-shell)
./install.sh                   # copy snapshot into $HOME (no symlinks)
```

| Command | Description |
|---|---|
| `./install.sh` | copy general groups into `$HOME` with editor prompt (backs up overwritten files to `~/.dotfiles-backup/<timestamp>/`) |
| `./install.sh --me` | also copy machine-specific & `personal/` (`.gitconfig`, `mimeapps.list`) and install `proton-cachyos-slr` (no backup) |
| `./install.sh --proton` | install only `proton-cachyos-slr` |
| `./install.sh wm shell term` | copy specific groups only |
| `./install.sh --sync` | pull changed live files back into the repo and prompt for new files |
| `./install.sh --uninstall` | restore latest backup from `~/.dotfiles-backup/` and remove newly added files |

Other OS scripts: `installation/install-fedora.sh` and `installation/install-aerynos.sh` (shared packages live in `installation/packages-common.txt`).

## Keys

| | |
|---|---|
| <kbd>Ctrl</kbd>+<kbd>Space</kbd> · <kbd>Alt</kbd>+<kbd>Space</kbd> | spotlight launcher · spotlight bar |
| <kbd>Mod</kbd>+<kbd>T</kbd> | terminal (kitty) |
| <kbd>Ctrl</kbd>+<kbd>&#92;</kbd> · <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>&#92;</kbd> | yazi · dfiles file manager |
| <kbd>Mod</kbd>+<kbd>O</kbd> · <kbd>Mod</kbd>+<kbd>1</kbd>…<kbd>9</kbd> | overview · workspaces |
| <kbd>Mod</kbd>+<kbd>Alt</kbd>+<kbd>0</kbd>…<kbd>7</kbd> · <kbd>Mod</kbd>+<kbd>Alt</kbd>+<kbd>-</kbd> / <kbd>=</kbd> | column presets (87/63/50/37%) · 50/50 & 63/37 split |
| <kbd>Mod</kbd>+<kbd>Y</kbd> · <kbd>Mod</kbd>+<kbd>,</kbd> | wallpapers · dux settings |
| <kbd>Mod</kbd>+<kbd>N</kbd> · <kbd>Mod</kbd>+<kbd>V</kbd> | notifications · clipboard |
| <kbd>Print</kbd> · <kbd>Mod</kbd>+<kbd>Print</kbd> | screenshot · capture toolbar |
| <kbd>Mod</kbd>+<kbd>Alt</kbd>+<kbd>L</kbd> · <kbd>Mod</kbd>+<kbd>X</kbd> | lock screen · power menu |
| <kbd>Mod</kbd>+<kbd>?</kbd> | keybind cheat sheet |

## Layout

`wm` (`umbriel`, `dms`, portals) · `shell` (`zsh`, `starship`, `sheldon`, `atuin`) · `term` (`kitty`, `fastfetch`, `btop`, `cava`, `qman`, `glow`, `lazygit`) · `editors` (`mitos`, `micro`, `zed`, `fresh`) · `apps` (`yazi`, `dfiles`, `mpv`, flags) · `theming` (`matugen`, GTK/Qt, Darkly, `environment.d`) · `assets` (`fonts`, `wallpapers`) · `personal` *(opt-in via `--me`)* · `installation` *(OS package scripts)*

<sub>umbriel · dux shell · matugen · kitty · mitos · micro · zed · yazi · adw-gtk3 · darkly · MIT license</sub>
