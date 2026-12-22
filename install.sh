#!/usr/bin/env bash
set -euo pipefail

# $DANKDOTS_DIR overrides the checkout location (default: this script's dir).
REPO_DIR="${DANKDOTS_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)}"
BACKUP_ROOT="${HOME}/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

DRY_RUN=false
VERBOSE=false
NO_BACKUP=false
SKIP_DEPS=false
PERSONAL=false
MODE="install"
DISTRO=""
MOSS_MODEL_WARNED=false
ARCH_SYNCED=false
REQUESTED_PACKAGES=()
SELECTED_PACKAGES=()
INSTALL_NVIM=false
INSTALL_MICRO=false
INSTALL_FRESH=false

# Personal packages: skipped by default so anyone can run `./install.sh` safely.
# Included automatically with `./install.sh --me` (or `--personal`).
PERSONAL_PACKAGES=(git personal)

# Files containing this placeholder are rendered into $HOME instead of being
# symlinked, so absolute home paths work for whoever installs the dots.
HOME_PLACEHOLDER="@HOME@"

# Colors (disabled when not a tty, or with NO_COLOR / TERM=dumb)
if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-}" != "dumb" ]]; then
  RED=$'\033[0;31m'
  GREEN=$'\033[0;32m'
  YELLOW=$'\033[0;33m'
  BLUE=$'\033[0;34m'
  CYAN=$'\033[0;36m'
  BOLD=$'\033[1m'
  RESET=$'\033[0m'
else
  RED='' GREEN='' YELLOW='' BLUE='' CYAN='' BOLD='' RESET=''
fi

info()    { printf '%s %s\n' "${BLUE}[info]${RESET}" "$*"; }
ok()      { printf '%s   %s\n' "${GREEN}[ok]${RESET}" "$*"; }
warn()    { printf '%s %s\n' "${YELLOW}[warn]${RESET}" "$*"; }
err()     { printf '%s  %s\n' "${RED}[err]${RESET}" "$*" >&2; }
section() { printf '\n%s==> %s%s\n' "${BOLD}${CYAN}" "$*" "${RESET}"; }

has_cmd() { command -v "$1" >/dev/null 2>&1; }

die() {
  err "$*"
  exit 1
}

read_os_release_field() {
  local file="$1" target="$2" line key val
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" == \#* || "$line" != *=* ]] && continue
    key="${line%%=*}"
    [[ "$key" == "$target" ]] || continue
    val="${line#*=}"
    val="${val%\"}"
    val="${val#\"}"
    val="${val%\'}"
    val="${val#\'}"
    printf '%s\n' "${val,,}"
    return 0
  done < "$file"
}

# Detect host distro via DANKDOTS_DISTRO override, os-release (/etc or /usr/lib
# on stateless aerynOS), or package manager fallback.
detect_distro() {
  local override="${DANKDOTS_DISTRO:-}"
  if [[ -n "$override" ]]; then
    case "${override,,}" in
      fedora|aerynos|arch)
        DISTRO="${override,,}"
        return 0
        ;;
      *)
        die "Unsupported DANKDOTS_DISTRO: $override (expected: fedora, aerynos, arch)"
        ;;
    esac
  fi

  local os_release="" id="" id_like=""
  if [[ -r /etc/os-release ]]; then
    os_release="/etc/os-release"
  elif [[ -r /usr/lib/os-release ]]; then
    os_release="/usr/lib/os-release"
  fi

  if [[ -n "$os_release" ]]; then
    id="$(read_os_release_field "$os_release" ID)"
    id_like="$(read_os_release_field "$os_release" ID_LIKE)"
  fi

  case "$id" in
    aerynos|serpentos)                                     DISTRO="aerynos"; return 0 ;;
    fedora)                                                DISTRO="fedora"; return 0 ;;
    arch|cachyos|endeavouros|manjaro|garuda|artix|arcolinux) DISTRO="arch"; return 0 ;;
  esac

  case " $id_like " in
    *" fedora "*) DISTRO="fedora"; return 0 ;;
    *" arch "*)   DISTRO="arch"; return 0 ;;
  esac

  if has_cmd moss; then
    DISTRO="aerynos"
  elif has_cmd dnf; then
    DISTRO="fedora"
  elif has_cmd pacman; then
    DISTRO="arch"
  else
    DISTRO="unknown"
  fi
}

# Every mutating command goes through run() so --dry-run and --verbose
# share one chokepoint: dry-run prints instead of executing, verbose
# prints and executes. Returns the command's exit status.
run() {
  if [[ "$DRY_RUN" == true || "$VERBOSE" == true ]]; then
    printf '   $ %s\n' "$*"
  fi
  if [[ "$DRY_RUN" == true ]]; then
    return 0
  fi
  "$@"
}

# Temp files/dirs registered here are removed on exit, however we leave.
TMP_PATHS=()
register_tmp() { TMP_PATHS+=("$1"); }
cleanup_tmp() {
  if (( ${#TMP_PATHS[@]} > 0 )); then
    rm -rf -- "${TMP_PATHS[@]}"
  fi
}
trap cleanup_tmp EXIT

# True when $1 is a symlink pointing at $2.
is_link_to() {
  local link="$1" target="$2"
  [[ -L "$link" ]] || return 1
  [[ "$(readlink -f -- "$link" 2>/dev/null || true)" == "$(readlink -f -- "$target")" ]]
}

# Print file $3 with every literal occurrence of $1 replaced by $2.
# Literal (awk index/substr), so $HOME needs no sed-regex escaping.
replace_literal() {
  FROM="$1" TO="$2" awk '
    BEGIN { from = ENVIRON["FROM"]; to = ENVIRON["TO"] }
    {
      line = $0; out = ""
      while ((i = index(line, from)) > 0) {
        out = out substr(line, 1, i - 1) to
        line = substr(line, i + length(from))
      }
      print out line
    }' "$3"
}

usage() {
  local prog
  prog="$(basename -- "$0")"
  cat <<EOF
Usage: $prog [OPTIONS] [PACKAGE...]

Install, unlink, or sync dankdots (Fedora / aerynOS / Arch Linux + Niri + Dux shell).
Running ./$prog with no arguments installs the full Dux shell stack
and links all desktop/shell configs (skipping personal identity configs like git).

Options:
      --me, --personal  Include personal configs (git, mimeapps, display profiles), gaming apps (Lutris, ProtonPlus), and moss-extra-packages on aerynOS
  -n, --dry-run         Preview changes without modifying anything
  -v, --verbose         Print each command before running it
  -l, --list            List available packages and exit
      --no-backup       Replace existing files without backing them up
      --skip-deps       Skip system packages, Oh My Zsh, and app installation
      --unlink          Remove symlinks/rendered files pointing into this repository
      --uninstall       Unlink configs and restore the latest ~/.dotfiles-backup/
      --sync            Copy live files from \$HOME back into this repository
  -h, --help            Show this help message

Environment:
  DANKDOTS_DIR          Override checkout location (default: script directory)
  DANKDOTS_DISTRO       Override auto-detected distro (fedora | aerynos | arch)
  NO_COLOR              Disable colored output

Examples:
  ./$prog                # Full Dux shell setup (auto-detects Fedora, aerynOS, or Arch)
  ./$prog --me           # Full setup + personal git config & gaming apps
  ./$prog --dry-run      # Preview full install
  ./$prog zsh kitty niri # Install only zsh, kitty, and niri
  ./$prog --unlink nvim  # Remove nvim symlinks
  ./$prog --uninstall    # Remove linked configs and restore latest backup
  ./$prog --sync         # Pull live changes from \$HOME into repo
EOF
}

discover_packages() {
  local dir name
  for dir in "$REPO_DIR"/*/; do
    [[ -d "$dir" ]] || continue
    name="$(basename -- "$dir")"
    [[ "$name" == ".git" || "$name" == "archive" || "$name" == "ly" ]] && continue
    printf '%s\n' "$name"
  done | sort
}

is_personal_package() {
  local pkg="$1" p
  for p in "${PERSONAL_PACKAGES[@]}"; do
    [[ "$pkg" == "$p" ]] && return 0
  done
  return 1
}

is_template_file() {
  grep -qIF -- "$HOME_PLACEHOLDER" "$1" 2>/dev/null
}

# Substitute @HOME@ with $HOME when installing a template file.
render_template() {
  replace_literal "$HOME_PLACEHOLDER" "$HOME" "$1"
}

# Reverse substitution, used by --sync so live files do not bake in $HOME.
unrender_template() {
  replace_literal "$HOME" "$HOME_PLACEHOLDER" "$1"
}

list_packages() {
  local pkg
  while IFS= read -r pkg; do
    if is_personal_package "$pkg"; then
      printf '%s (opt-in)\n' "$pkg"
    else
      printf '%s\n' "$pkg"
    fi
  done < <(discover_packages)
}

# All packages except the personal ones skipped by a default install.
default_packages() {
  local pkg
  while IFS= read -r pkg; do
    is_personal_package "$pkg" || printf '%s\n' "$pkg"
  done < <(discover_packages)
}

backup_target() {
  local target="$1"
  local rel="${target#"$HOME"/}"
  local backup_path="${BACKUP_ROOT}/${rel}"

  if [[ "$NO_BACKUP" == true ]]; then
    run rm -rf -- "$target"
    return 0
  fi

  run mkdir -p -- "$(dirname -- "$backup_path")"
  run mv -- "$target" "$backup_path"
  if [[ "$DRY_RUN" == false ]]; then
    warn "backed up $target -> $backup_path"
  fi
}

link_file() {
  local src="$1" dst="$2"

  if is_link_to "$dst" "$src"; then
    ok "already linked: $dst"
    return
  fi
  # Anything else in the way (file, or a symlink pointing elsewhere) is backed up.
  if [[ -e "$dst" || -L "$dst" ]]; then
    backup_target "$dst"
  fi

  run mkdir -p -- "$(dirname -- "$dst")"
  run ln -s -- "$src" "$dst"
  if [[ "$DRY_RUN" == false ]]; then
    ok "linked $dst -> $src"
  fi
}

template_file() {
  local src="$1" dst="$2" tmp

  if [[ -f "$dst" && ! -L "$dst" ]] && cmp -s -- <(render_template "$src") "$dst"; then
    ok "already rendered: $dst"
    return
  fi

  # An older install may have symlinked the raw template; replace that link,
  # back up anything else, then write the rendered copy.
  if is_link_to "$dst" "$src"; then
    run rm -f -- "$dst"
  elif [[ -e "$dst" || -L "$dst" ]]; then
    backup_target "$dst"
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[dry-run] would render $dst from $src (${HOME_PLACEHOLDER} -> $HOME)"
    return 0
  fi

  tmp="$(mktemp)"
  register_tmp "$tmp"
  render_template "$src" >"$tmp"
  run mkdir -p -- "$(dirname -- "$dst")"
  run mv -- "$tmp" "$dst"
  chmod --reference="$src" "$dst" 2>/dev/null || true
  ok "rendered $dst from $src"
}

install_file() {
  local src="$1"
  local dst="$2"

  if is_template_file "$src"; then
    template_file "$src" "$dst"
  else
    link_file "$src" "$dst"
  fi
}

unlink_file() {
  local src="$1" dst="$2"

  if is_template_file "$src"; then
    unlink_template "$src" "$dst"
    return
  fi

  if ! is_link_to "$dst" "$src"; then
    return 0
  fi
  run rm -- "$dst"
  if [[ "$DRY_RUN" == false ]]; then
    ok "unlinked $dst"
  fi
}

unlink_template() {
  local src="$1" dst="$2"

  if [[ -L "$dst" || ! -e "$dst" ]]; then
    return 0
  fi

  # Only remove a copy we generated; never delete user edits.
  if ! cmp -s -- <(render_template "$src") "$dst"; then
    warn "left modified file in place: $dst"
    return
  fi

  run rm -- "$dst"
  if [[ "$DRY_RUN" == false ]]; then
    ok "removed rendered $dst"
  fi
}

sync_file() {
  local repo_file="$1" live_file="$2"

  if [[ ! -e "$live_file" ]]; then
    return 0
  fi

  if is_template_file "$repo_file"; then
    sync_template "$repo_file" "$live_file"
    return 0
  fi

  # A symlink to the repo file, or identical contents, is already in sync.
  if is_link_to "$live_file" "$repo_file"; then
    return 0
  fi
  if cmp -s -- "$live_file" "$repo_file"; then
    return 0
  fi

  run cp -a -- "$live_file" "$repo_file"
  if [[ "$DRY_RUN" == false ]]; then
    ok "synced $live_file -> $repo_file"
  fi
}

sync_template() {
  local repo_file="$1" live_file="$2"

  if cmp -s -- <(render_template "$repo_file") "$live_file"; then
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[dry-run] would sync $live_file -> $repo_file (back to $HOME_PLACEHOLDER)"
    return
  fi

  # Truncating the repo file in place keeps its permissions.
  unrender_template "$live_file" >"$repo_file"
  ok "synced $live_file -> $repo_file (back to $HOME_PLACEHOLDER)"
}

# Hardware-specific display profiles, only installed with --me.
is_machine_specific_file() {
  case "$1" in
    .config/niri/dms/outputs.kdl|.config/dms/monitors.json) return 0 ;;
    *) return 1 ;;
  esac
}

# GTK/Qt theme files DMS regenerates; skipped on a global --sync.
is_dms_generated_theme_file() {
  case "$1" in
    .config/gtk-3.0/settings.ini|.config/gtk-4.0/settings.ini|.config/qt5ct/qt5ct.conf|.config/qt6ct/qt6ct.conf) return 0 ;;
    *) return 1 ;;
  esac
}

process_package() {
  local pkg="$1"
  local pkg_dir="${REPO_DIR}/${pkg}"
  local src rel dst

  if [[ ! -d "$pkg_dir" && -d "${REPO_DIR}/archive/${pkg}" ]]; then
    pkg_dir="${REPO_DIR}/archive/${pkg}"
  fi

  if [[ ! -d "$pkg_dir" ]]; then
    err "Unknown package: $pkg"
    return 1
  fi

  section "Package: $pkg"

  while IFS= read -r -d '' src; do
    rel="${src#"$pkg_dir"/}"
    dst="${HOME}/${rel}"

    if [[ "$MODE" == "install" && "$PERSONAL" == false ]] && is_machine_specific_file "$rel"; then
      info "Skipping machine-specific display profile: $rel (pass --me to include)"
      continue
    fi

    if [[ "$MODE" == "sync" && ${#REQUESTED_PACKAGES[@]} -eq 0 ]] && is_dms_generated_theme_file "$rel"; then
      info "Skipping DMS-generated theme file: $rel (pass 'theme' explicitly to sync)"
      continue
    fi

    case "$MODE" in
      install)           install_file "$src" "$dst" ;;
      unlink|uninstall)  unlink_file "$src" "$dst" ;;
      sync)              sync_file "$src" "$dst" ;;
    esac
  done < <(find "$pkg_dir" \( -type f -o -type l \) -print0 | sort -z)
}

restore_latest_backup() {
  local backup_parent="${HOME}/.dotfiles-backup"
  local latest="" dir restored=0 bak_file rel dst
  [[ -d "$backup_parent" ]] || return 0

  # Glob expansion is sorted, so the last directory wins.
  for dir in "$backup_parent"/*/; do
    [[ -d "$dir" ]] && latest="$dir"
  done
  [[ -n "$latest" ]] || return 0
  latest="${latest%/}"

  section "Restoring backup: $latest"
  while IFS= read -r -d '' bak_file; do
    rel="${bak_file#"$latest"/}"
    dst="${HOME}/${rel}"

    if [[ -e "$dst" || -L "$dst" ]]; then
      continue
    fi

    run mkdir -p -- "$(dirname -- "$dst")"
    run mv -- "$bak_file" "$dst"
    if [[ "$DRY_RUN" == false ]]; then
      ok "restored $dst"
    fi
    ((restored += 1))
  done < <(find "$latest" \( -type f -o -type l \) -print0 | sort -z)

  if (( restored == 0 )); then
    info "No matching files to restore from $latest"
  elif [[ "$DRY_RUN" == false ]]; then
    find "$latest" -type d -empty -delete 2>/dev/null || true
  fi
}

clone_if_missing() {
  local url="$1"
  local dest="$2"
  local label="$3"

  if [[ -d "$dest" ]]; then
    ok "$label already installed ($dest)"
    return
  fi

  if ! has_cmd git; then
    warn "git not found; cannot install $label"
    return
  fi

  if [[ "$DRY_RUN" == false ]]; then
    info "Installing $label..."
  fi
  run mkdir -p -- "$(dirname -- "$dest")"
  run git clone --depth=1 -- "$url" "$dest"
  if [[ "$DRY_RUN" == false ]]; then
    ok "Installed $label"
  fi
}

moss_warn_if_system_model() {
  if [[ "$MOSS_MODEL_WARNED" == false && -f /etc/moss/system-model.kdl ]]; then
    MOSS_MODEL_WARNED=true
    warn "/etc/moss/system-model.kdl is present (moss model mode): packages added now may be removed on the next 'moss sync' unless added to that file"
  fi
}

strip_ansi() {
  sed -E $'s/\x1b\\[[0-9;]*m//g'
}

moss_list_pkgs() {
  local filter="$1"
  NO_COLOR=1 moss pkg list "$filter" 2>/dev/null \
    | strip_ansi \
    | awk 'NF >= 2 { print $1 }' || true
}

# Look up a moss repo by exact URI first, then by ID.
# Prints "<match>\t<id>\t<disabled>" where match is "url" or "name", disabled is 0 or 1.
moss_find_repo() {
  local target_name="$1" target_url="$2"
  NO_COLOR=1 moss repo list 2>/dev/null \
    | strip_ansi \
    | awk -v tname="$target_name" -v turl="$target_url" '
        /^[[:space:]]*-[[:space:]]+/ {
          sub(/^[[:space:]]*-[[:space:]]+/, "")
          eq = index($0, " = ")
          if (eq == 0) next
          id = substr($0, 1, eq - 1)
          rest = substr($0, eq + 3)
          disabled = 0
          if (rest ~ / \(disabled\)$/) {
            disabled = 1
            sub(/ \(disabled\)$/, "", rest)
          }
          sub(/ \[[0-9]+\]$/, "", rest)
          if (rest == turl) {
            printf "url\t%s\t%d\n", id, disabled
            found = 1
            exit
          }
          if (id == tname) {
            name_hit = id "\t" disabled
          }
        }
        END {
          if (!found && name_hit != "") {
            printf "name\t%s\n", name_hit
          }
        }' || true
}

moss_sync_if_safe() {
  if [[ -f /etc/moss/system-model.kdl ]]; then
    moss_warn_if_system_model
    [[ "$DRY_RUN" == false ]] && info "Refreshing moss repositories (skipping 'moss sync' in model mode)..."
    run sudo moss repo update
  else
    [[ "$DRY_RUN" == false ]] && info "Updating moss repositories and syncing system packages (avoids partial-upgrade ABI mismatches)..."
    run sudo moss -y sync --update
  fi
}

# Check installed/available packages and install any missing ones via moss.
# Usage: moss_install_packages [--refresh all|none|<repo>] <label> <pkg...>
moss_install_packages() {
  local refresh="all"
  if [[ "${1:-}" == "--refresh" ]]; then
    refresh="$2"
    shift 2
  fi
  local label="$1"
  shift
  local pkgs=("$@")

  moss_warn_if_system_model

  local -A installed_map=()
  local pkg
  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] && installed_map["$pkg"]=1
  done < <(moss_list_pkgs --installed)

  local missing_pkgs=()
  for pkg in "${pkgs[@]}"; do
    [[ -n "${installed_map[$pkg]:-}" ]] && continue
    missing_pkgs+=("$pkg")
  done

  if (( ${#missing_pkgs[@]} == 0 )); then
    ok "All $label already installed"
    return 0
  fi

  if [[ "$refresh" != "none" ]]; then
    if [[ "$refresh" == "all" ]]; then
      moss_sync_if_safe
    else
      [[ "$DRY_RUN" == false ]] && info "Refreshing moss repository '$refresh'..."
      run sudo moss repo update "$refresh"
    fi
  fi

  if [[ "$DRY_RUN" == true ]]; then
    run sudo moss -y pkg add "${missing_pkgs[@]}"
    return 0
  fi

  local -A avail_map=()
  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] && avail_map["$pkg"]=1
  done < <(moss_list_pkgs --available)

  local installable_pkgs=() unavailable_pkgs=()
  if (( ${#avail_map[@]} > 0 )); then
    for pkg in "${missing_pkgs[@]}"; do
      if [[ -n "${avail_map[$pkg]:-}" ]]; then
        installable_pkgs+=("$pkg")
      else
        unavailable_pkgs+=("$pkg")
      fi
    done
  else
    installable_pkgs=("${missing_pkgs[@]}")
  fi

  if (( ${#unavailable_pkgs[@]} > 0 )); then
    warn "Packages not currently in enabled moss repos (skipping): ${unavailable_pkgs[*]}"
  fi

  if (( ${#installable_pkgs[@]} > 0 )); then
    info "Installing missing $label via moss: ${installable_pkgs[*]}"
    run sudo moss -y pkg add "${installable_pkgs[@]}"
    ok "Installed $label"
  fi
}

find_aur_helper() {
  if has_cmd paru; then
    printf 'paru\n'
  elif has_cmd yay; then
    printf 'yay\n'
  fi
}

arch_sync_if_safe() {
  if [[ "$ARCH_SYNCED" == true ]]; then
    return 0
  fi
  ARCH_SYNCED=true
  [[ "$DRY_RUN" == false ]] && info "Syncing Arch repositories and upgrading system packages (avoids partial upgrades)..."
  run sudo pacman -Syu --noconfirm
}

install_sys_pkg() {
  local pkg="$1"
  local bin="${2:-$1}"

  if has_cmd "$bin"; then
    ok "$pkg already installed ($(command -v "$bin"))"
    return 0
  fi

  case "$DISTRO" in
    fedora)
      if has_cmd dnf; then
        if [[ "$DRY_RUN" == false ]]; then
          info "Installing $pkg via dnf..."
        fi
        run sudo dnf install -y "$pkg"
        if [[ "$DRY_RUN" == false ]]; then
          ok "Installed $pkg"
        fi
      else
        warn "dnf not found; please install $pkg manually"
      fi
      ;;
    aerynos)
      if has_cmd moss; then
        moss_warn_if_system_model
        if [[ "$DRY_RUN" == false ]]; then
          info "Installing $pkg via moss..."
        fi
        run sudo moss -y pkg add "$pkg"
        if [[ "$DRY_RUN" == false ]]; then
          ok "Installed $pkg"
        fi
      elif [[ "$DRY_RUN" == true ]]; then
        run sudo moss -y pkg add "$pkg"
      else
        warn "moss not found; please install $pkg manually"
      fi
      ;;
    arch)
      if has_cmd pacman; then
        arch_sync_if_safe
        if [[ "$DRY_RUN" == false ]]; then
          info "Installing $pkg via pacman..."
        fi
        run sudo pacman -S --needed --noconfirm "$pkg"
        if [[ "$DRY_RUN" == false ]]; then
          ok "Installed $pkg"
        fi
      elif [[ "$DRY_RUN" == true ]]; then
        run sudo pacman -S --needed --noconfirm "$pkg"
      else
        warn "pacman not found; please install $pkg manually"
      fi
      ;;
    *)
      warn "Unsupported package manager ($DISTRO); please install $pkg manually"
      ;;
  esac
}

bootstrap_dux_shell() {
  section "Installing Dux shell (official installer)"
  local installer_url="https://install.duxlabs.dev"

  if has_cmd dms; then
    ok "Dux shell already installed ($(command -v dms))"
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    if [[ "$DISTRO" == "aerynos" ]] && has_cmd moss; then
      moss_sync_if_safe
    elif [[ "$DISTRO" == "arch" ]] && has_cmd pacman; then
      arch_sync_if_safe
    fi
    info "[dry-run] would run official Dux shell installer: $installer_url"
    return
  fi

  # Sync rolling distros before duxinstall adds packages so partial upgrades
  # cannot cause ABI mismatches against older system libraries.
  if [[ "$DISTRO" == "aerynos" ]] && has_cmd moss; then
    moss_sync_if_safe
  elif [[ "$DISTRO" == "arch" ]] && has_cmd pacman; then
    arch_sync_if_safe
  fi

  if ! has_cmd curl; then
    install_sys_pkg curl
    if [[ "$DRY_RUN" == false ]] && ! has_cmd curl; then
      die "curl not found; install curl or run $installer_url manually first"
    fi
  fi

  info "Launching official Dux shell installer ($installer_url)..."
  local tmp_installer status=0
  tmp_installer="$(mktemp)"
  register_tmp "$tmp_installer"
  if ! curl -fsSL "$installer_url" -o "$tmp_installer"; then
    die "Failed to download Dux shell installer ($installer_url)"
  fi

  # Run from a file (not a pipe) so the interactive installer keeps full TTY access.
  # The EXIT trap removes $tmp_installer.
  sh "$tmp_installer" || status=$?

  if (( status != 0 )); then
    err "Dux shell installer exited with status $status; stopping before linking configs"
    exit "$status"
  fi

  hash -r
  ok "Dux shell installation complete"
}

# Companion packages shared by Fedora and aerynOS. Dux stack packages
# (niri, dux-shell, matugen, dux-files, dux-search, ...) are installed by
# duxinstall on both distros.
companion_packages() {
  local pkgs=(
    zsh kitty mpv fastfetch cava
    eza bat zoxide btop
    qt6ct papirus-icon-theme
    curl unzip fontconfig
  )
  [[ "${INSTALL_NVIM:-false}" == true ]] && pkgs+=(neovim)
  [[ "${INSTALL_MICRO:-false}" == true ]] && pkgs+=(micro)
  printf '%s\n' "${pkgs[@]}"
}

bootstrap_packages_fedora() {
  local extra_pkgs=()
  mapfile -t extra_pkgs < <(companion_packages)
  extra_pkgs+=(adw-gtk3-theme adwaita-sans-fonts)
  local terra_pkgs=(starship yazi darkly)
  [[ "${INSTALL_FRESH:-false}" == true ]] && terra_pkgs+=(fresh)

  if ! has_cmd dnf; then
    warn "dnf not found; skipping automatic Fedora package installation"
    return
  fi

  # Missing packages from both lists; remember if any of them needs Terra.
  local missing_pkgs=() pkg
  local missing_terra=false
  for pkg in "${extra_pkgs[@]}" "${terra_pkgs[@]}"; do
    rpm -q "$pkg" >/dev/null 2>&1 && continue
    missing_pkgs+=("$pkg")
    case " ${terra_pkgs[*]} " in
      *" $pkg "*) missing_terra=true ;;
    esac
  done

  local needs_terra=false
  if [[ "$missing_terra" == true ]] && ! rpm -q terra-release >/dev/null 2>&1; then
    needs_terra=true
  fi

  if (( ${#missing_pkgs[@]} == 0 )); then
    ok "All companion & CLI packages already installed"
  elif [[ "$DRY_RUN" == true ]]; then
    if [[ "$needs_terra" == true ]]; then
      info "[dry-run] would enable Terra repository (for starship, yazi, darkly)"
    fi
    info "[dry-run] would run: sudo dnf install -y --skip-unavailable ${missing_pkgs[*]}"
  else
    if [[ "$needs_terra" == true ]]; then
      info "Enabling Terra repository (for starship, yazi, darkly)..."
      run sudo dnf install -y --nogpgcheck --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release || true
    fi
    info "Installing missing packages via dnf: ${missing_pkgs[*]}"
    run sudo dnf install -y --skip-unavailable "${missing_pkgs[@]}"
    ok "Installed companion & CLI packages"
  fi
}

bootstrap_packages_aerynos() {
  local pkgs=()
  mapfile -t pkgs < <(companion_packages)
  pkgs+=(starship yazi adw-gtk3 adwaita-fonts)
  [[ "${INSTALL_FRESH:-false}" == true ]] && pkgs+=(fresh)

  info "Note: darkly Qt style is not packaged in aerynOS repos (skipping; qt6ct handles Qt6 theming)"

  if ! has_cmd moss; then
    if [[ "$DRY_RUN" == true ]]; then
      info "[dry-run] moss not found locally; on aerynOS would run:"
      run sudo moss -y sync --update
      run sudo moss -y pkg add "${pkgs[@]}"
      return 0
    fi
    warn "moss not found; skipping automatic aerynOS package installation"
    return 0
  fi

  moss_install_packages "companion & CLI packages" "${pkgs[@]}"
}

bootstrap_packages_arch() {
  local pkgs=() aur_pkgs=(darkly-bin)
  mapfile -t pkgs < <(companion_packages)
  pkgs+=(starship yazi adw-gtk-theme adwaita-fonts)
  [[ "${INSTALL_FRESH:-false}" == true ]] && aur_pkgs+=(fresh-editor-bin)

  local aur_helper=""
  aur_helper="$(find_aur_helper || true)"

  if ! has_cmd pacman; then
    if [[ "$DRY_RUN" == true ]]; then
      info "[dry-run] pacman not found locally; on Arch Linux would run:"
      arch_sync_if_safe
      run sudo pacman -S --needed --noconfirm "${pkgs[@]}"
      if [[ -n "$aur_helper" ]]; then
        run "$aur_helper" -S --needed --noconfirm "${aur_pkgs[@]}"
      else
        info "[dry-run] AUR packages (if paru/yay is installed): ${aur_pkgs[*]}"
      fi
      return 0
    fi
    warn "pacman not found; skipping automatic Arch Linux package installation"
    return 0
  fi

  local missing_pkgs=() missing_aur=() pkg
  for pkg in "${pkgs[@]}"; do
    pacman -Qq "$pkg" >/dev/null 2>&1 && continue
    missing_pkgs+=("$pkg")
  done

  for pkg in "${aur_pkgs[@]}"; do
    case "$pkg" in
      darkly-bin)
        if pacman -Qq darkly-bin >/dev/null 2>&1 || pacman -Qq darkly >/dev/null 2>&1; then
          continue
        fi
        ;;
      fresh-editor-bin)
        if pacman -Qq fresh-editor-bin >/dev/null 2>&1 || pacman -Qq fresh-editor >/dev/null 2>&1 || has_cmd fresh; then
          continue
        fi
        ;;
      *)
        pacman -Qq "$pkg" >/dev/null 2>&1 && continue
        ;;
    esac
    missing_aur+=("$pkg")
  done

  if (( ${#missing_pkgs[@]} == 0 )); then
    ok "All official companion & CLI packages already installed"
  else
    arch_sync_if_safe
    [[ "$DRY_RUN" == false ]] && info "Installing missing packages via pacman: ${missing_pkgs[*]}"
    run sudo pacman -S --needed --noconfirm "${missing_pkgs[@]}"
    [[ "$DRY_RUN" == false ]] && ok "Installed companion & CLI packages"
  fi

  if (( ${#missing_aur[@]} == 0 )); then
    ok "All AUR packages already installed"
  elif [[ "$EUID" -eq 0 ]]; then
    warn "Running as root; skipping AUR packages (${missing_aur[*]}). Install as a regular user with paru or yay."
  elif [[ -z "$aur_helper" ]]; then
    warn "No AUR helper (paru/yay) found; skipping AUR packages: ${missing_aur[*]}"
    info "Install them later with: paru -S --needed ${missing_aur[*]} (or yay)"
  else
    [[ "$DRY_RUN" == false ]] && info "Installing AUR packages via ${aur_helper}: ${missing_aur[*]}"
    if ! run "$aur_helper" -S --needed --noconfirm "${missing_aur[@]}"; then
      warn "Some AUR packages failed to install via ${aur_helper}; continuing with dotfile linking"
    elif [[ "$DRY_RUN" == false ]]; then
      ok "Installed AUR packages"
    fi
  fi
}

bootstrap_packages() {
  section "Installing companion & CLI packages"

  case "$DISTRO" in
    fedora)  bootstrap_packages_fedora ;;
    aerynos) bootstrap_packages_aerynos ;;
    arch)    bootstrap_packages_arch ;;
    *)       warn "Unsupported distro ($DISTRO); skipping automatic system package installation" ;;
  esac

  # Ensure screenshots directory referenced by niri exists
  run mkdir -p -- "$HOME/Pictures/Screenshots"
}

bootstrap_anilist_updater() {
  section "Installing latest mpv-anilist-updater"
  local repo_url="https://github.com/AzuredBlue/mpv-anilist-updater"
  local installer_url="https://raw.githubusercontent.com/AzuredBlue/mpv-anilist-updater/main/installers/unix.sh"
  local target_dir="${HOME}/.config/mpv/scripts/mpv-anilist-updater"
  local version_file="${target_dir}/.installed-version"
  local installed_tag="" latest_tag=""

  if [[ "$DRY_RUN" == true ]]; then
    info "[dry-run] would check latest mpv-anilist-updater release and run $installer_url if outdated"
    return
  fi

  if ! has_cmd curl; then
    warn "curl not found; cannot install mpv-anilist-updater"
    return
  fi

  if [[ ! -d "${target_dir}/.git" && -f "${target_dir}/main.lua" && -f "$version_file" ]]; then
    IFS= read -r installed_tag < "$version_file" || true
  fi

  latest_tag="$(curl -fsSI "$repo_url/releases/latest" 2>/dev/null | tr -d '\r' | awk 'tolower($1) == "location:" { sub(".*/releases/tag/", "", $2); print $2 }' || true)"

  if [[ -n "$latest_tag" && -n "$installed_tag" && "$installed_tag" == "$latest_tag" ]]; then
    ok "mpv-anilist-updater already up to date (${installed_tag})"
    return
  fi

  if [[ -z "$latest_tag" && -f "${target_dir}/main.lua" ]]; then
    warn "Could not check latest mpv-anilist-updater release; keeping existing install"
    return
  fi

  # Download to a file first (as in bootstrap_dux_shell), then run it.
  # The dots link ~/.config/mpv, so always target that directory. Without this,
  # the upstream installer prefers a Flatpak/Snap mpv config when one exists.
  if [[ -n "$installed_tag" && -n "$latest_tag" ]]; then
    info "Updating mpv-anilist-updater (${installed_tag} -> ${latest_tag})..."
  else
    info "Fetching the latest release from GitHub..."
  fi
  local tmp_installer
  tmp_installer="$(mktemp)"
  register_tmp "$tmp_installer"
  if ! run curl -fsSL "$installer_url" -o "$tmp_installer"; then
    warn "mpv-anilist-updater installation failed; mpv works without it"
    return 0
  fi

  if MPV_CONFIG_DIR="${HOME}/.config/mpv" /bin/bash "$tmp_installer"; then
    if [[ -n "$latest_tag" && -d "$target_dir" && ! -d "${target_dir}/.git" ]]; then
      printf '%s\n' "$latest_tag" > "$version_file"
    fi
    if [[ -n "$installed_tag" && -n "$latest_tag" ]]; then
      ok "Updated mpv-anilist-updater (${installed_tag} -> ${latest_tag})"
    elif [[ -n "$latest_tag" ]]; then
      ok "Installed mpv-anilist-updater (${latest_tag})"
    else
      ok "Installed latest mpv-anilist-updater"
    fi
  else
    warn "mpv-anilist-updater installation failed; mpv works without it"
  fi
}

# Print "<tag>\t<release_id>" for the latest Proton-CachyOS release.
# Tag comes from the GitHub API, falling back to the /releases/latest redirect.
proton_release_info() {
  local repo_url="https://github.com/CachyOS/proton-cachyos"
  local api_url="https://api.github.com/repos/CachyOS/proton-cachyos/releases/latest"
  local api_json tag="" release_id=""

  api_json="$(curl -fsSL "$api_url" 2>/dev/null || true)"
  if [[ -n "$api_json" ]]; then
    tag="$(printf '%s\n' "$api_json" | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
    release_id="$(printf '%s\n' "$api_json" | sed -n 's/^[[:space:]]*"id":[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -n 1)"
  fi
  if [[ -z "$tag" ]]; then
    tag="$(curl -fsSI "$repo_url/releases/latest" | tr -d '\r' | awk 'tolower($1) == "location:" { sub(".*/releases/tag/", "", $2); print $2 }')"
  fi
  printf '%s\t%s\n' "$tag" "$release_id"
}

bootstrap_shared_proton() {
  section "Shared Proton-CachyOS (Steam & Lutris)"
  local compat_dir="${HOME}/.local/share/Steam/compatibilitytools.d"
  local target_dir="${compat_dir}/Proton-CachyOS Latest"
  local repo_url="https://github.com/CachyOS/proton-cachyos"
  local existing="" dir reply arch variant_id tag="" release_id=""
  local asset url tmp_dir extracted orig_name

  for dir in "$compat_dir"/Proton-CachyOS* "$compat_dir"/proton-cachyos*; do
    if [[ -d "$dir" ]]; then
      existing="$dir"
      break
    fi
  done

  if [[ -n "$existing" ]]; then
    ok "Proton-CachyOS already installed ($existing) — shared by Steam & Lutris"
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    if [[ "$PERSONAL" == true ]]; then
      info "[dry-run] would install shared Proton-CachyOS into $target_dir (used by Steam & Lutris)"
    else
      info "[dry-run] would ask to install shared Proton-CachyOS into $target_dir (used by Steam & Lutris)"
    fi
    return
  fi

  if [[ "$PERSONAL" == false ]]; then
    if [[ ! -t 0 ]]; then
      info "Non-interactive shell; skipping shared Proton-CachyOS prompt"
      return
    fi
    read -r -p "Install latest Proton-CachyOS shared between Steam and Lutris? [y/N] " reply
    if [[ ! "$reply" =~ ^[Yy]$ ]]; then
      info "Skipped shared Proton-CachyOS installation"
      return
    fi
  fi

  if ! has_cmd curl || ! has_cmd tar; then
    warn "curl or tar not found; install Proton-CachyOS via ProtonPlus instead"
    return
  fi

  case "$(uname -m)" in
    x86_64)  arch="x86_64"; variant_id="x86-64" ;;
    aarch64) arch="arm64";  variant_id="arm64" ;;
    *)
      warn "Unsupported architecture $(uname -m) for Proton-CachyOS"
      return
      ;;
  esac

  info "Fetching latest Proton-CachyOS release..."
  IFS=$'\t' read -r tag release_id < <(proton_release_info)
  if [[ -z "$tag" ]]; then
    warn "Could not resolve latest Proton-CachyOS release; install it via ProtonPlus instead"
    return
  fi

  asset="proton-${tag}-${arch}.tar.xz"
  url="${repo_url}/releases/download/${tag}/${asset}"
  tmp_dir="$(mktemp -d)"
  register_tmp "$tmp_dir"  # EXIT trap removes it, including on error returns

  info "Downloading ${asset}..."
  if ! run curl -fL "$url" -o "${tmp_dir}/${asset}"; then
    warn "Failed to download ${url}; install Proton-CachyOS via ProtonPlus instead"
    return 0
  fi

  run mkdir -p -- "${tmp_dir}/extract" "$compat_dir"
  if ! run tar -xJf "${tmp_dir}/${asset}" -C "${tmp_dir}/extract"; then
    warn "Failed to extract ${asset}; install Proton-CachyOS via ProtonPlus instead"
    return 0
  fi

  extracted="$(find "${tmp_dir}/extract" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  if [[ -z "$extracted" ]]; then
    warn "Unexpected archive layout in ${asset}; install Proton-CachyOS via ProtonPlus instead"
    return 0
  fi

  # Match ProtonPlus's "Proton-CachyOS Latest" layout so Steam, Lutris, and ProtonPlus all see & manage it.
  if [[ -f "${extracted}/compatibilitytool.vdf" ]]; then
    orig_name="$(basename -- "$extracted")"
    replace_literal "$orig_name" "Proton-CachyOS Latest" "${extracted}/compatibilitytool.vdf" >"${tmp_dir}/tool.vdf"
    cat -- "${tmp_dir}/tool.vdf" >"${extracted}/compatibilitytool.vdf"
  fi
  if [[ -n "$release_id" ]]; then
    printf '{"runner_endpoint":"https://api.github.com/repos/CachyOS/proton-cachyos/releases","runner_title":"Proton-CachyOS","tag":"%s","provider_id":"proton-cachyos","tool_id":"steam-system/proton/proton-cachyos","launcher_id":"steam-system","variant_id":"%s","release_id":"%s"}' \
      "$tag" "$variant_id" "$release_id" >"${extracted}/.protonplus"
  fi

  run mv -- "$extracted" "$target_dir"
  ok "Installed Proton-CachyOS Latest (${tag}) into $target_dir (shared by Steam, Lutris & ProtonPlus)"
}

bootstrap_moss_extra_packages() {
  local repo_name="extra"
  local repo_url="https://arprge.gitlab.io/moss-extra-packages/stone.index"
  local repo_desc="extra packages"
  local extra_pkgs=(
    thinkfan
    mitos-bin
    qview-c
    sunbird
    zen-browser-bin
    gdu
    gum
    tealdeer
  )

  section "Enabling moss-extra-packages & installing personal packages"

  if ! has_cmd moss; then
    if [[ "$DRY_RUN" == true ]]; then
      info "[dry-run] moss not found locally; on aerynOS would run:"
      run sudo moss repo add "$repo_name" "$repo_url" -p 0 -c "$repo_desc"
      run sudo moss -y pkg add "${extra_pkgs[@]}"
      return 0
    fi
    warn "moss not found; skipping moss-extra-packages setup"
    return 0
  fi

  moss_warn_if_system_model

  local match="" matched_id="" matched_disabled="" refresh="none"
  IFS=$'\t' read -r match matched_id matched_disabled < <(moss_find_repo "$repo_name" "$repo_url") || true

  if [[ "$match" == "url" ]]; then
    if [[ "$matched_disabled" == "1" ]]; then
      if [[ "$DRY_RUN" == false ]]; then
        info "Enabling moss repo '$matched_id'..."
      fi
      run sudo moss repo enable "$matched_id"
    else
      ok "moss repo '$matched_id' already configured and enabled"
      refresh="$matched_id"
    fi
  elif [[ "$match" == "name" ]]; then
    warn "moss repo '$matched_id' already exists with a different URL; skipping repo add"
  else
    if [[ "$DRY_RUN" == false ]]; then
      info "Adding moss repo '$repo_name' ($repo_url)..."
    fi
    # `moss repo add` enables and refreshes the new repository automatically.
    run sudo moss repo add "$repo_name" "$repo_url" -p 0 -c "$repo_desc"
  fi

  moss_install_packages --refresh "$refresh" "moss-extra-packages" "${extra_pkgs[@]}"
}

bootstrap_personal_apps() {
  if [[ "$DISTRO" == "aerynos" ]]; then
    bootstrap_moss_extra_packages
  fi

  section "Installing personal gaming apps (Lutris, ProtonPlus)"

  install_sys_pkg lutris

  if ! has_cmd flatpak && [[ "$DISTRO" == "aerynos" || "$DISTRO" == "arch" ]]; then
    install_sys_pkg flatpak
  fi

  if ! has_cmd flatpak; then
    warn "flatpak not found; cannot install ProtonPlus (com.vysp3r.ProtonPlus)"
  elif [[ "$DRY_RUN" == false ]] && flatpak info com.vysp3r.ProtonPlus >/dev/null 2>&1; then
    # Probe skipped under --dry-run: `flatpak info` creates dirs in $HOME.
    ok "ProtonPlus already installed (com.vysp3r.ProtonPlus)"
  else
    if [[ "$DRY_RUN" == false ]]; then
      info "Installing ProtonPlus via Flatpak..."
    fi
    run flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    run flatpak install -y flathub com.vysp3r.ProtonPlus
    if [[ "$DRY_RUN" == false ]]; then
      ok "Installed ProtonPlus"
    fi
  fi
}

bootstrap_fonts() {
  section "Installing Nerd Fonts & refreshing font cache"
  local font_dir="${HOME}/.local/share/fonts"

  if [[ -f "${font_dir}/GoogleSansCodeNerdFont-Regular.ttf" ]] || fc-list : family 2>/dev/null | grep -qi "GoogleSansCode Nerd Font"; then
    ok "GoogleSansCode Nerd Font already installed"
  elif ! has_cmd curl || ! has_cmd unzip; then
    warn "curl or unzip not found; skipping GoogleSansCode Nerd Font download"
  elif [[ "$DRY_RUN" == true ]]; then
    info "[dry-run] would download GoogleSansCode Nerd Font into $font_dir"
  else
    info "Downloading GoogleSansCode Nerd Font..."
    local tmp_zip
    tmp_zip="$(mktemp --suffix=.zip)"
    register_tmp "$tmp_zip"
    run mkdir -p -- "$font_dir"
    if run curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/GoogleSansCode.zip" -o "$tmp_zip"; then
      run unzip -qo "$tmp_zip" "*.ttf" -d "$font_dir"
      if [[ "$DRY_RUN" == false ]]; then
        ok "Installed GoogleSansCode Nerd Font"
      fi
    else
      warn "Failed to download GoogleSansCode Nerd Font"
    fi
  fi

  if has_cmd fc-cache; then
    if [[ "$DRY_RUN" == true ]]; then
      run fc-cache -f "$font_dir"
    else
      fc-cache -f "$font_dir" >/dev/null 2>&1 || true
      ok "Refreshed font cache ($font_dir)"
    fi
  fi
}

bootstrap_zsh_deps() {
  section "Bootstrapping Oh My Zsh & Zsh plugins"
  local omz_dir="${ZSH:-$HOME/.oh-my-zsh}"
  local custom_dir="${ZSH_CUSTOM:-$omz_dir/custom}"

  clone_if_missing "https://github.com/ohmyzsh/ohmyzsh.git" "$omz_dir" "Oh My Zsh"
  clone_if_missing "https://github.com/zsh-users/zsh-autosuggestions.git" \
    "$custom_dir/plugins/zsh-autosuggestions" "zsh-autosuggestions"
  clone_if_missing "https://github.com/zsh-users/zsh-syntax-highlighting.git" \
    "$custom_dir/plugins/zsh-syntax-highlighting" "zsh-syntax-highlighting"
}

check_tools() {
  section "Checking recommended tools"
  local tools=(
    zsh starship kitty ms fresh nvim mpv dms niri dfiles dsearch
    yazi fastfetch cava matugen eza bat zoxide btop micro
  )
  local missing=()
  local t
  for t in "${tools[@]}"; do
    if has_cmd "$t"; then
      ok "$t ($(command -v "$t"))"
    else
      warn "$t (not found in PATH)"
      missing+=("$t")
    fi
  done

  if (( ${#missing[@]} > 0 )); then
    printf "\n"
    info "Missing tools: ${missing[*]}"
    case "$DISTRO" in
      aerynos) info "Install them with moss (e.g., sudo moss pkg add ...)." ;;
      fedora)  info "Install them with dnf (e.g., sudo dnf install ...)." ;;
      arch)    info "Install them with pacman (e.g., sudo pacman -S --needed ...)." ;;
      *)       info "Install them with your package manager." ;;
    esac
  fi
}

prompt_editor_choices() {
  local modal_choice="1" quick_choice="1"
  local keep_mitos=false keep_nvim=false keep_fresh=false keep_micro=false
  local filtered=() p

  if [[ -t 0 ]]; then
    section "Editor selection"
    printf "  1) mitos (Helix fork) [default]\n"
    printf "  2) nvim (archived LazyVim)\n"
    printf "  3) both (mitos + nvim)\n"
    printf "  4) none\n"
    read -r -p "Main modal editor [1-4, default 1]: " modal_choice
    modal_choice="${modal_choice:-1}"

    printf "\n  1) fresh [default]\n"
    printf "  2) micro\n"
    printf "  3) both (fresh + micro)\n"
    printf "  4) nano (leave system nano, skip micro & fresh)\n"
    read -r -p "Quick terminal editor [1-4, default 1]: " quick_choice
    quick_choice="${quick_choice:-1}"
  fi

  case "$modal_choice" in
    1) keep_mitos=true ;;
    2) keep_nvim=true ;;
    3) keep_mitos=true; keep_nvim=true ;;
    4) ;;
    *) warn "Unknown choice '$modal_choice', defaulting to mitos"; keep_mitos=true ;;
  esac

  case "$quick_choice" in
    1) keep_fresh=true ;;
    2) keep_micro=true ;;
    3) keep_fresh=true; keep_micro=true ;;
    4) ;;
    *) warn "Unknown choice '$quick_choice', defaulting to fresh"; keep_fresh=true ;;
  esac

  # Filter the editor packages; everything else passes through untouched.
  # main() derives INSTALL_NVIM/MICRO/FRESH from the filtered list.
  for p in "${SELECTED_PACKAGES[@]}"; do
    case "$p" in
      mitos) if [[ "$keep_mitos" == true ]]; then filtered+=("$p"); fi ;;
      nvim)  if [[ "$keep_nvim" == true ]]; then filtered+=("$p"); fi ;;
      fresh) if [[ "$keep_fresh" == true ]]; then filtered+=("$p"); fi ;;
      micro) if [[ "$keep_micro" == true ]]; then filtered+=("$p"); fi ;;
      *)     filtered+=("$p") ;;
    esac
  done
  if [[ "$keep_nvim" == true && -d "${REPO_DIR}/archive/nvim" ]]; then
    filtered+=("nvim")
  fi
  SELECTED_PACKAGES=("${filtered[@]}")
}

# Fast-forward the checkout first, but only from a clean tree: never pull
# over uncommitted edits, and never fail the install over an update check.
maybe_pull() {
  [[ -d "${REPO_DIR}/.git" ]] || return 0
  has_cmd git || return 0
  if [[ -n "$(git -C "$REPO_DIR" status --porcelain 2>/dev/null)" ]]; then
    warn "working tree has uncommitted changes; skipping git pull"
    return 0
  fi
  if [[ "$DRY_RUN" == false ]]; then
    info "Updating checkout (git pull --ff-only)..."
  fi
  run git -C "$REPO_DIR" pull --ff-only || warn "git pull failed; continuing with the current checkout"
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--dry-run)   DRY_RUN=true ;;
      -v|--verbose)   VERBOSE=true ;;
      -l|--list)      list_packages; exit 0 ;;
      --me|--personal) PERSONAL=true ;;
      --no-backup)    NO_BACKUP=true ;;
      --skip-deps)    SKIP_DEPS=true ;;
      --unlink)       MODE="unlink" ;;
      --uninstall)    MODE="uninstall" ;;
      --sync)         MODE="sync" ;;
      -h|--help)      usage; exit 0 ;;
      -*)
        err "Unknown option: $1"
        usage
        exit 1
        ;;
      *)
        REQUESTED_PACKAGES+=("$1")
        ;;
    esac
    shift
  done

  local packages=() skipped=() pkg
  if (( ${#REQUESTED_PACKAGES[@]} > 0 )); then
    packages=("${REQUESTED_PACKAGES[@]}")
  elif [[ "$MODE" == "install" && "$PERSONAL" == false ]]; then
    # Personal packages stay out of the default install unless --me/--personal is passed;
    # sync/unlink still cover them so their live files can round-trip through the repo.
    mapfile -t packages < <(default_packages)

    for pkg in "${PERSONAL_PACKAGES[@]}"; do
      if [[ -d "${REPO_DIR}/${pkg}" ]]; then
        skipped+=("$pkg")
      fi
    done
    if (( ${#skipped[@]} > 0 )); then
      info "Skipping personal package(s): ${skipped[*]} (pass --me to include)"
    fi
  else
    mapfile -t packages < <(discover_packages)
  fi

  if (( ${#packages[@]} == 0 )); then
    die "No packages found in $REPO_DIR"
  fi

  detect_distro

  info "Repository: $REPO_DIR"
  info "Distro:     $DISTRO"
  info "Mode:       $MODE (dry-run=$DRY_RUN, personal=$PERSONAL)"

  if [[ "$MODE" == "install" ]]; then
    maybe_pull
  fi

  local is_full_install=false
  if (( ${#REQUESTED_PACKAGES[@]} == 0 )); then
    is_full_install=true
  fi

  if [[ "$MODE" == "install" && "$is_full_install" == true ]]; then
    SELECTED_PACKAGES=("${packages[@]}")
    prompt_editor_choices
    packages=("${SELECTED_PACKAGES[@]}")
  fi

  # One pass over the final package list sets every conditional-setup flag.
  local has_dux=false has_desktop=false has_zsh=false has_mpv=false has_fonts=false
  for pkg in "${packages[@]}"; do
    case "$pkg" in
      dms|niri) has_dux=true ;;
      desktop)  has_desktop=true ;;
      zsh)      has_zsh=true ;;
      mpv)      has_mpv=true ;;
      fonts)    has_fonts=true ;;
      nvim)     INSTALL_NVIM=true ;;
      micro)    INSTALL_MICRO=true ;;
      fresh)    INSTALL_FRESH=true ;;
    esac
  done

  local want_dux_setup=false
  if [[ "$is_full_install" == true || "$has_dux" == true ]]; then
    want_dux_setup=true
  fi

  # 1. Native Dux shell installer & system packages (before linking configs so
  #    upstream defaults are backed up and replaced cleanly by our dotfiles).
  if [[ "$MODE" == "install" && "$SKIP_DEPS" == false ]]; then
    if [[ "$want_dux_setup" == true ]]; then
      bootstrap_dux_shell
    fi
    if [[ "$want_dux_setup" == true || "$has_desktop" == true ]]; then
      bootstrap_packages
    fi
  fi

  # 2. Link/render dotfiles (or unlink/uninstall/sync).
  for pkg in "${packages[@]}"; do
    process_package "$pkg"
  done

  # 3. Post-link setup: tools that write into linked config dirs, fonts, etc.
  if [[ "$MODE" == "install" && "$SKIP_DEPS" == false ]]; then
    if [[ "$has_zsh" == true ]]; then
      bootstrap_zsh_deps
    fi
    if [[ "$has_mpv" == true ]]; then
      bootstrap_anilist_updater
    fi
    if [[ "$has_fonts" == true ]]; then
      bootstrap_fonts
    fi
    if [[ "$PERSONAL" == true ]]; then
      bootstrap_personal_apps
    fi
    if [[ "$is_full_install" == true || "$PERSONAL" == true ]]; then
      bootstrap_shared_proton
    fi
    if [[ "$is_full_install" == true ]]; then
      check_tools
    fi
  elif [[ "$MODE" == "uninstall" ]]; then
    restore_latest_backup
    if has_cmd fc-cache && [[ "$DRY_RUN" == false ]]; then
      fc-cache -f "${HOME}/.local/share/fonts" >/dev/null 2>&1 || true
    fi
  fi

  printf "\n"
  ok "Done!"

  if [[ "$MODE" == "install" ]]; then
    printf "\nNext steps:\n"
    info "Open a new shell (exec zsh) to pick up the zsh config"
    info "Log out and back in for Dux shell services to start"
    info "After tweaking live configs, run ./install.sh --sync to save them back"
  fi
}

main "$@"
