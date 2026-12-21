# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="robbyrussell"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change the frequency the auto-updater is run (in days).
zstyle ':omz:update' frequency 13

# Uncomment the following line to set how old an update must be before it's applied, manually or via the auto-updater (in days).
# zstyle ':omz:update' cooldown 10

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"
setopt correct

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
# ---------------------------------------------------------------------------
# Environment (migrated from ~/.bashrc on 2026-10-24)
# ---------------------------------------------------------------------------

# User binaries and tool paths
typeset -U path
path=(
  "$HOME/.local/bin"
  "$HOME/bin"
  "$HOME/go/bin"
  "$HOME/.tokenharbor/bin"
  "$HOME/.opencode/bin"
  $path
)
export PATH

# Wayland backend for Firefox
export MOZ_ENABLE_WAYLAND=1

# Token Harbor CLI environment
if [ -f "$HOME/.tokenharbor/env.sh" ]; then
  source "$HOME/.tokenharbor/env.sh"
fi

# History: deduplicate and share between open terminals
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_REDUCE_BLANKS
setopt SHARE_HISTORY

plugins=(
  zsh-autosuggestions
  history-substring-search
  z
  extract
  colored-man-pages
  sudo
  opencode
  zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# Keep comments readable while following Kitty/DMS ANSI colors (default fg=black matches background)
ZSH_HIGHLIGHT_STYLES[comment]='fg=244'

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
if [[ -n $SSH_CONNECTION ]]; then
  export EDITOR='ms'
else
  export EDITOR='ms'
fi

export EDITOR='ms'
export VISUAL='fresh'

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# flatpak alliases
alias fup="flatpak update"
alias fin="flatpak install"

# eza aliases (icons need a Nerd Font, which is installed)
# --binary: sizes in Ki/Mi/Gi (1024-based) instead of eza's default k/M/G.
# A bare number with no suffix (e.g. `17`, `512`) means that many bytes
# (< 1 KiB) -- eza/GNU ls never append a unit to byte-sized files.
# --total-size: `ls -l`/`ll` show recursive directory totals instead of
# the directory entry size. eza computes it eagerly (walks every subdir)
# even in grid/tree view -- 5ms plain `ls` in ~ became 5.7s -- so `ls`
# only passes it when a long flag is present, and `lt` (no size column
# in tree view) omits it entirely. `ls -l` in huge trees (e.g. ~) still
# pays the walk; use `eza -l` directly to bypass.
unalias ls 2>/dev/null # drop Oh My Zsh's `ls` alias (must precede the if-block: zsh parses it whole before executing)
if (( $+commands[eza] )); then
  ls() {
    local arg has_long=0
    for arg in "$@"; do
      case "$arg" in
        --) break ;;
        --long) has_long=1 ;;
        -[!-]*)
          [[ "$arg" == *l* ]] && has_long=1
          ;;
      esac
    done
    if (( has_long )); then
      eza --icons=auto --group-directories-first --total-size --binary "$@"
    else
      eza --icons=auto --group-directories-first --binary "$@"
    fi
  }
  alias ll='eza -lah --icons=auto --group-directories-first --git --total-size --binary'
  alias la='ls -a'
  alias lt='eza --tree --level=2 --icons=auto --binary'
else
  # GNU/BSD ls fallback: -h = human-readable sizes by default.
  # (coreutils ls cannot show recursive directory totals in -l view.)
  alias ls='ls -h'
  alias ll='ls -lah'
  alias la='ls -ha'
fi

# bat as a pager-less cat replacement
if (( $+commands[bat] )); then
  alias cat='bat --style=plain --paging=never'
fi

# bat: use the terminal palette so it matches the kitty/matugen theme
export BAT_THEME=ansi

# Yazi wrapper: cd into the last visited directory when yazi exits
function y() {
  local tmp cwd
  tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
  command yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  if [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && [ -d "$cwd" ]; then
    builtin cd -- "$cwd"
  fi
  command rm -f -- "$tmp"
}

# Directory icon for Starship (in-process, avoids spawning sh per prompt)
_starship_update_dir_icon() {
  case "$PWD" in
    "$HOME") export STARSHIP_DIR_ICON="󰋜" ;;
    "$HOME/Desktop"*) export STARSHIP_DIR_ICON="󰟀" ;;
    "$HOME/Documents"*) export STARSHIP_DIR_ICON="󰈙" ;;
    "$HOME/Downloads"*) export STARSHIP_DIR_ICON="󰇚" ;;
    "$HOME/Music"*) export STARSHIP_DIR_ICON="󰎈" ;;
    "$HOME/Pictures"*) export STARSHIP_DIR_ICON="󰉏" ;;
    "$HOME/Videos"*) export STARSHIP_DIR_ICON="󰕧" ;;
    "$HOME/Projects"*|"$HOME/Workspace"*) export STARSHIP_DIR_ICON="󰏗" ;;
    "$HOME/GitHub"*) export STARSHIP_DIR_ICON="󰊤" ;;
    "$HOME/.config"*|"/etc"*) export STARSHIP_DIR_ICON="󰒓" ;;
    "$HOME/.ssh"*) export STARSHIP_DIR_ICON="󰢬" ;;
    "$HOME/.local"*) export STARSHIP_DIR_ICON="󰉉" ;;
    "$HOME/.cache"*|"/tmp"*) export STARSHIP_DIR_ICON="󰃨" ;;
    *) export STARSHIP_DIR_ICON="󰜥" ;;
  esac
}
autoload -Uz add-zsh-hook
add-zsh-hook chpwd _starship_update_dir_icon
_starship_update_dir_icon

# Cached shell integrations (regenerated when binaries update)
_zsh_cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
[[ -d "$_zsh_cache_dir" ]] || mkdir -p "$_zsh_cache_dir"

if (( $+commands[starship] )); then
  _starship_cache="$_zsh_cache_dir/starship_init.zsh"
  if [[ ! -f "$_starship_cache" || "$commands[starship]" -nt "$_starship_cache" ]]; then
    starship init zsh >| "$_starship_cache"
  fi
  source "$_starship_cache"
fi

if (( $+commands[zoxide] )); then
  _zoxide_cache="$_zsh_cache_dir/zoxide_init.zsh"
  if [[ ! -f "$_zoxide_cache" || "$commands[zoxide]" -nt "$_zoxide_cache" ]]; then
    zoxide init zsh >| "$_zoxide_cache"
  fi
  source "$_zoxide_cache"
fi
unset _zsh_cache_dir _starship_cache _zoxide_cache

# bun completions
[ -s "/home/nkaet/.bun/_bun" ] && source "/home/nkaet/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"


# Added by Antigravity CLI installer
export PATH="/home/nkaet/.local/bin:$PATH"

#micro
export MICRO_TRUECOLOR=1
export PATH="$HOME/.cargo/bin:$PATH"

# moonbit
export PATH="$HOME/.moon/bin:$PATH"
