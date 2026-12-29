# ========== Environment ==========
typeset -U path
path=("$HOME/.local/bin" "$HOME/.cargo/bin" $path)
export PATH

export PATH=$PATH:/usr/local/go/bin
export PATH=$PATH:$(go env GOPATH)/bin


export EDITOR="ms"
export VISUAL="micro"
export MOZ_ENABLE_WAYLAND=1
export MICRO_TRUECOLOR=1
export BAT_THEME="ansi"

# ========== History & Options ==========
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
_zsh_cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
mkdir -p "${HISTFILE:h}" "$_zsh_cache_dir"
HISTSIZE=50000
SAVEHIST=50000

setopt HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS HIST_SAVE_NO_DUPS SHARE_HISTORY EXTENDED_HISTORY
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT
setopt INTERACTIVE_COMMENTS CORRECT

# ========== Cache Helper ==========
_cache_source() {
  local name="$1" bin="$2" dep="$3"; shift 3
  local cache="$_zsh_cache_dir/${name}.zsh"
  if [[ ! -f "$cache" || "$commands[$bin]" -nt "$cache" || ( -n "$dep" && "$dep" -nt "$cache" ) ]]; then
    "$@" >| "$cache"
  fi
  source "$cache"
}

# ========== Completion ==========
fpath=("${XDG_DATA_HOME:-$HOME/.local/share}/sheldon/repos/github.com/zsh-users/zsh-completions/src" $fpath)
autoload -Uz compinit
if [[ -n "$_zsh_cache_dir/zcompdump"(#qN.mh+24) ]]; then
  compinit -d "$_zsh_cache_dir/zcompdump"
else
  compinit -C -d "$_zsh_cache_dir/zcompdump"
fi

zstyle ':completion:*' menu no
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*:*:*:*:processes' command 'ps -u $USER -o pid,user,comm -w -w'
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:complete:(cd|z|__zoxide_z):*' fzf-preview 'eza -1 --color=always --icons=auto $realpath'
zstyle ':fzf-tab:complete:z:*' query-string input
zstyle ':fzf-tab:complete:(cat|less|bat|micro|ms|rm|cp|mv):*' fzf-preview '[[ -d $realpath ]] && eza -1 --color=always --icons=auto $realpath || bat --color=always --style=numbers --line-range=:200 $realpath 2>/dev/null'
zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-preview '[[ $group == "[process ID]" ]] && ps --pid=$word -o cmd --no-headers -w -w'
zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-flags '--preview-window=down:3:wrap'

# ========== Keybindings ==========
WORDCHARS=${WORDCHARS/\//}
bindkey -e
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# ========== Aliases & Functions ==========
ls() {
  local arg has_long=0
  for arg in "$@"; do
    case "$arg" in
      --) break ;;
      --long) has_long=1 ;;
      -[!-]*) [[ "$arg" == *l* ]] && has_long=1 ;;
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
alias cat='bat --style=plain --paging=never'
alias less='bat --paging=always'
alias find='fd'
alias grep='rg'
alias man='qman'

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias c='clear'
alias df='df -h'
alias free='free -h'
alias fup='flatpak update'
alias fin='flatpak install'

alias zrc='$EDITOR ~/.zshrc && source ~/.zshrc'
alias umbr='$EDITOR ~/.config/umbriel/config.toml'
alias umbrk='$EDITOR ~/.config/umbriel/modules/keybinds.toml'

y() {
  local tmp cwd
  tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
  command yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [[ -n "$cwd" && "$cwd" != "$PWD" && -d "$cwd" ]] && builtin cd -- "$cwd"
  command rm -f -- "$tmp"
}

# ========== FZF ==========
export FZF_DEFAULT_OPTS='--color=16,bg+:8,fg+:15,hl:6,hl+:14,pointer:6,prompt:6,marker:2,spinner:6,header:4,info:4'
export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --strip-cwd-prefix --hidden --follow --exclude .git'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always --icons=auto {}'"
source /usr/share/fzf/key-bindings.zsh
source /usr/share/fzf/completion.zsh

# ========== Integrations ==========
_cache_source zoxide_init  zoxide   "" zoxide init zsh
_zoxide_z_complete() {
  [[ "${#words[@]}" -eq "${CURRENT}" ]] || return 0
  if [[ "${#words[@]}" -eq 2 && "${words[2]}" != (./*|../*|/*) ]]; then
    local -a dirs query=()
    [[ -n "${words[2]}" ]] && query=("${words[2]}" "")
    dirs=(${(f)"$(command zoxide query -l --exclude "$PWD" -- "${query[@]}" 2>/dev/null)"})
    if (( ${#dirs} )); then
      compadd -U -V zoxide -f -- "${dirs[@]}"
      compstate[list]=force
      compstate[insert]=menu
    else
      _cd -/
    fi
  else
    __zoxide_z_complete "$@"
  fi
}
compdef _zoxide_z_complete z
_cache_source atuin_init   atuin    "" atuin init zsh --disable-up-arrow
_cache_source direnv_init  direnv   "" direnv hook zsh
_cache_source umbriel_comp umbriel  "" umbriel completions zsh

# ========== Plugins ==========
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_USE_ASYNC=1
_cache_source sheldon_init sheldon "${XDG_CONFIG_HOME:-$HOME/.config}/sheldon/plugins.toml" sheldon source

_fsh_apply_theme_overrides() {
  if (( ${+FAST_HIGHLIGHT_STYLES} )); then
    FAST_HIGHLIGHT_STYLES[path]='fg=cyan'
    FAST_HIGHLIGHT_STYLES[pathseparator]='fg=cyan'
    FAST_HIGHLIGHT_STYLES[path-to-dir]='fg=cyan,underline'
    FAST_HIGHLIGHT_STYLES[comment]='fg=8'
  fi
}
zsh-defer _fsh_apply_theme_overrides

# ========== Prompt ==========
_starship_update_dir_icon() {
  case "$PWD" in
    "$HOME")                               export STARSHIP_DIR_ICON="󰋜" ;;
    "$HOME/Desktop"*)                      export STARSHIP_DIR_ICON="󰟀" ;;
    "$HOME/Documents"*)                    export STARSHIP_DIR_ICON="󰈙" ;;
    "$HOME/Downloads"*)                    export STARSHIP_DIR_ICON="󰇚" ;;
    "$HOME/Music"*)                        export STARSHIP_DIR_ICON="󰎈" ;;
    "$HOME/Pictures"*)                     export STARSHIP_DIR_ICON="󰉏" ;;
    "$HOME/Videos"*)                       export STARSHIP_DIR_ICON="󰕧" ;;
    "$HOME/Projects"*|"$HOME/Workspace"*)  export STARSHIP_DIR_ICON="󰏗" ;;
    "$HOME/GitHub"*)                       export STARSHIP_DIR_ICON="󰊤" ;;
    "$HOME/.config"*|"/etc"*)              export STARSHIP_DIR_ICON="󰒓" ;;
    "$HOME/.ssh"*)                         export STARSHIP_DIR_ICON="󰢬" ;;
    "$HOME/.local"*)                       export STARSHIP_DIR_ICON="󰉉" ;;
    "$HOME/.cache"*|"/tmp"*)               export STARSHIP_DIR_ICON="󰃨" ;;
    *)                                     export STARSHIP_DIR_ICON="󰜥" ;;
  esac
}
autoload -Uz add-zsh-hook
add-zsh-hook chpwd _starship_update_dir_icon
_starship_update_dir_icon

_cache_source starship_init starship "" starship init zsh

# ========== Cleanup ==========
unfunction _cache_source
unset _zsh_cache_dir

# ---------- Proxy ----------
proxyon() {
  local gw
  gw=$(ip route 2>/dev/null | awk '/^default/ {print $3; exit}')
  if [[ -z "$gw" ]]; then
    print -u2 "No default gateway found"
    return 1
  fi
  export ALL_PROXY="socks5h://${gw}:1080"
  export HTTP_PROXY="$ALL_PROXY" HTTPS_PROXY="$ALL_PROXY"
  export all_proxy="$ALL_PROXY" http_proxy="$ALL_PROXY" https_proxy="$ALL_PROXY"
  export NO_PROXY="localhost,127.0.0.1,::1" no_proxy="localhost,127.0.0.1,::1"
  print "Proxy ON: $ALL_PROXY"
}
proxyoff() {
  unset ALL_PROXY HTTP_PROXY HTTPS_PROXY all_proxy http_proxy https_proxy NO_PROXY no_proxy
  print "Proxy OFF"
}
proxystatus() {
  print "ALL_PROXY=${ALL_PROXY:-<off>}"
}
