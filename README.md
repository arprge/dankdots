# dankdots

**umbriel on Arch / Fedora / aerynOS with dux shell**

![umbriel](.github/badges/umbriel.svg?v=1)
![Dux Shell](.github/badges/dux-shell.svg?v=2)
![Arch Linux](https://img.shields.io/badge/Arch%20Linux-a4d2f4?style=flat-square&labelColor=1d364a&logo=archlinux&logoColor=e8f4ff)
![Fedora](https://img.shields.io/badge/Fedora-a4c9ff?style=flat-square&labelColor=233b5c&logo=fedora&logoColor=e8f1ff)
![aerynOS](.github/badges/aerynos.svg?v=3)

<img width="1918" height="1078" alt="image" src="https://github.com/user-attachments/assets/b207bc54-00b3-48e6-bff5-8c8a6159fc5b" />

<details>
<summary><b>Other screenshots</b></summary>
<br>

<img width="1920" height="1080" alt="screenshot_2026-11-15_22-49-02" src="https://github.com/user-attachments/assets/c4fce994-2ae4-46c2-9eff-497ec28b726d" />
<img width="1920" height="1080" alt="screenshot_2026-11-15_22-49-51" src="https://github.com/user-attachments/assets/ba1e4fd2-7b1c-4461-bda8-c45c429ef921" />
<img width="1920" height="1080" alt="screenshot_2026-11-29_18-14-49" src="https://github.com/user-attachments/assets/7adb1595-7fd8-4735-8b0f-7aac09b7f1cc" />

#### Starship prompt:

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/85941f10-70be-44ad-96eb-d799b2668999" />

</details>

---

## | List |

```go
dotfiles := Stack{
  WM:      "umbriel · dux-shell", // niri -> archive/niri
  
  Shell:   "zsh · sheldon · atuin · fzf-tab · " +
           "zoxide · eza · bat · starship",
           
  Term:    "kitty · fastfetch · btop · cava · " +
           "qman · glow · lazygit",
           
  Theming: "matugen · adw-gtk3 · darkly · qt6ct",
  
  Editors: "mitos · fresh · micro · zed", // nvim -> archive/nvim
  
  Files:   "yazi · dfiles",
  
  Media:   "mpv (modernz, thumbfast)",
  
  Gaming:  "proton-cachyos-slr (Steam, Heronite, Lutris)", // single one for all
  
  Fonts:   "GoogleSansCode NF · JetBrains Mono NF",
}
```
see [list](installation/packages-common.txt)

---

## # ---- Custom stuff ----

```yaml
umbriel:
  effects: custom oklch-border shader, custom melt/unmelt animations
  blur: radius 5, passes 3, noise 0.01
  ui: drag_opacity 0.94, tab bar titles, top-left overview hot corner
  layout:
    Mod+Alt+0: 87%
    Mod+Alt+9: 63%
    Mod+Alt+8: 50%
    Mod+Alt+7: 37%

    Mod+Alt+-: 50% | 50%
    Mod+Alt+=: 63% | 37%

matugen:
  templates:
    - umbriel, oklch-border
    - mitos (matugen/choco + transparent)
    - qman, glow, kitty transparent surfaces

editors:
  mitos:
    base: Helix fork
    preview: Space m -> detached opaque glow -t (GitHub Dark, size|63%)
    normal:
      C-s: save
    insert:
      A-z / C-o: normal mode
      C-s / C-q: save / quit
      A-h/j/k/l: move
      A-w / A-b: word jump
      A-o: open line below
      A-u / A-U: undo / redo
    select:
      A-z: normal mode
      C-s: save

  zed:
    inherit: mitos
    mode: helix_mode
    keybinds: mirror
  micro: matugen & warm-stone themes

shell:
  zsh:
    init: cached _cache_source + 24h compinit
    history: 50k shared (dedup, extended, auto_cd)
    completion: fzf-tab previews (eza / bat / ps)
    fzf: fd backend + bat/eza Ctrl-T & Alt-C previews
    aliases:
      ls: smart eza wrapper (--total-size on -l)
      cat/less: bat
      find/grep/man: fd / rg / qman
      y: yazi cd-on-exit wrapper
  starship: custom prompt with per-directory icons

terminal:
  kitty:
    - pixel & momentum scroll (3.35 / 0.92), tuned cursor trail
    - powerline tabs, ctrl+shift+o/p opacity toggle
  qman: custom matugen theme (surface_container_high)

media_and_files:
  mpv:
    - gpu-next + vulkan + vaapi hwdec
    - ewa_lanczossharp/spline36/hermite, sigmoid upscaling
    - modernz & thumbfast
  yazi:
    - smart-enter & piper plugins, extra nerd icons
    - edit opener: micro / mitos (ms)
    - markdown: glow preview (github-dark) & open (glow -t)

system_and_gaming:
  proton: single system-wide proton-cachyos-slr #Steam, Heronite & Lutris via --proton / --me
  personal: dsearch low-CPU systemd drop-in, bare /etc/ly config under personal/ly/
```

---

## ./Install

```bash
git clone https://github.com/arprge/dankdots.git ~/dankdots
cd ~/dankdots

# Install packages (shared list: installation/packages-common.txt)
./installation/install-arch.sh
./installation/install-fedora.sh
./installation/install-aerynos.sh

# Install dotfiles
./install.sh
```

```text
Usage: ./install.sh [--me] [--sync [-y] | --uninstall | --proton] [pkg|app...]

  (default)    copy configs into $HOME (backups in ~/.dotfiles-backup/<ts>/)
  --me         include machine-specific, personal/ & proton-cachyos-slr (no backup)
  --proton     install only proton-cachyos-slr (Steam & Lutris/Heronite)
  --sync       interactively pick changed/new files from $HOME (accepts pkg or app names)
  -y, --yes    sync all changed tracked files without prompting (with --sync)
  --uninstall  restore latest backup from ~/.dotfiles-backup/ & remove added files
```

---

## [ Keys ]

```toml
[apps]
"Ctrl+Space"           = "spotlight toggle"
"Alt+Space"            = "spotlight toggle"
"Mod+T"                = "spawn kitty"
"Ctrl+Backslash"       = "spawn yazi (kitty-yazi)"
"Ctrl+Shift+Backslash" = "spawn dfiles"
"Alt+0"                = "keyboard-layout-next"

[dms]
"Mod+Y"                = "wallpaper"
"Mod+Comma"            = "settings toggle"
"Mod+N"                = "notifications toggle"
"Mod+V"                = "clipboard toggle"
"Mod+M"                = "processlist focusOrToggle"
"Mod+Shift+N"          = "notepad toggle"
"Mod+Alt+L"            = "lock"
"Mod+X"                = "powermenu toggle"
"Mod+Shift+Slash"      = "cheatsheet-toggle"

[screenshots]
"Print"                = "screenshot --no-notify"
"Mod+Print"            = "screenCaptureToolbar toggle"

[layout]
"Mod+O"                = "overview-toggle"
"Mod+1..9"             = "workspace-switch"
"Mod+Alt+0"            = "window-set-primary-extent 0.87"
"Mod+Alt+9"            = "window-set-primary-extent 0.63"
"Mod+Alt+8"            = "window-set-primary-extent 0.5"
"Mod+Alt+7"            = "window-set-primary-extent 0.37"
"Mod+Alt+Minus"        = "split 50/50"
"Mod+Alt+Equal"        = "split 63/37"
"Ctrl+Mod+L"           = "workspace-set-layout toggle"
"Ctrl+Mod+0..7"        = "scrolling | dwindle | master | stacking"
"Mod+W"                = "column-toggle-tabbed"
```

---

`wm` (`umbriel`, `dms`, portals) · `shell` (`zsh`, `starship`, `sheldon`, `atuin`) · `term` (`kitty`, `fastfetch`, `btop`, `cava`, `qman`, `glow`, `lazygit`) · `editors` (`mitos`, `micro`, `zed`, `fresh`) · `apps` (`yazi`, `dfiles`, `mpv`, flags) · `theming` (`matugen`, GTK/Qt, Darkly, `environment.d`) · `assets` (`fonts`, `wallpapers`) · `personal` _(opt-in via `--me`)_ · `installation` _(OS package scripts)_

<sub>umbriel · dux shell · matugen · kitty · mitos · micro · zed · yazi · adw-gtk3 · darkly · MIT license</sub>
