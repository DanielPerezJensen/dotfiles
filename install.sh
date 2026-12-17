#!/bin/bash
# Links the files in this repo into $HOME.
# Default: show the plan and change nothing. --apply: make the changes.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
BACKUP_ROOT="$HOME/.dotfiles-backup"
SKILL_BUNDLE='DanielPerezJensen/agent-skills#v3.1.0'
BUNDLE="$HOME/.apm/apm_modules/${SKILL_BUNDLE%#*}"
# APM writes here. A snapshot of these paths makes the APM step reversible.
LEGACY_APM_PATHS=".apm .config/opencode/skills .config/opencode/commands"
APM_PATHS="$LEGACY_APM_PATHS .agents/skills"

say() { printf '%s\n' "$*"; }
die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

entries() {
  grep -vE '^[[:space:]]*(#|$)' "$REPO/$1"
}

# Prints: ok | missing | file | other-link
state() {
  if [ -L "$2" ]; then
    if [ "$(readlink "$2")" = "$1" ] && [ -e "$2" ]; then echo ok; else echo other-link; fi
  elif [ -e "$2" ]; then
    echo file
  else
    echo missing
  fi
}

preflight() {
  case "$(uname)" in
    Darwin | Linux) ;;
    *) die "macOS or Linux (including WSL) only" ;;
  esac
  [ "$(id -u)" != 0 ] || die "do not run as root"
  command -v brew >/dev/null || die "install Homebrew first (https://brew.sh) and put brew on PATH"
  validate_links "$REPO" links.txt
}

validate_links() {
  local src dst
  while read -r src dst; do
    [ -e "$1/$src" ] || die "$2: missing $1/$src"
    case "$dst" in /* | *..*) die "$2: $dst must be a plain path under \$HOME" ;; esac
  done < <(entries "$2")
}

plan() {
  say "Homebrew packages:"
  HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file="$REPO/Brewfile" --no-upgrade --verbose || true
  say ""
  say "Links:"
  local src dst
  while read -r src dst; do
    case "$(state "$REPO/$src" "$HOME/$dst")" in
      ok) say "  ok       ~/$dst" ;;
      missing) say "  create   ~/$dst" ;;
      *)
        if diff -rq "$REPO/$src" "$HOME/$dst" >/dev/null 2>&1; then
          say "  replace  ~/$dst  (same content)"
        else
          say "  replace  ~/$dst  (DIFFERS, see: diff -ru ~/$dst $REPO/$src)"
        fi
        ;;
    esac
  done < <(entries links.txt)
  say ""
  say "Then: apm install -g --target opencode $SKILL_BUNDLE (shows a dry run first and asks)."
  say "If accepted, link the workflow from the installed package:"
  entries workflow-links.txt
  say "Nothing changed. Run '$0 --apply' to make these changes."
}

link_files() {
  local src dst s d bak="$3"
  while read -r src dst; do
    s="$1/$src"
    d="$HOME/$dst"
    case "$(state "$s" "$d")" in
      ok) continue ;;
      file | other-link)
        mkdir -p "$(dirname "$bak/$dst")"
        mv "$d" "$bak/$dst"
        echo "backup $dst" >>"$bak/manifest"
        ;;
    esac
    mkdir -p "$(dirname "$d")"
    ln -s "$s" "$d"
    echo "link $dst" >>"$bak/manifest"
    say "  linked ~/$dst"
  done < <(entries "$2")
}

apply() {
  brew bundle install --file="$REPO/Brewfile" --no-upgrade

  local stamp bak answer
  stamp="$(date +%Y%m%d-%H%M%S)"
  bak="$BACKUP_ROOT/$stamp"
  mkdir -p "$BACKUP_ROOT"
  mkdir "$bak"
  : >"$bak/manifest"
  link_files "$REPO" links.txt "$bak"

  local p
  for p in $APM_PATHS; do
    if [ -e "$HOME/$p" ]; then
      mkdir -p "$(dirname "$bak/apm-before/$p")"
      cp -Rp "$HOME/$p" "$bak/apm-before/$p"
    fi
  done
  echo "apm-snapshot" >>"$bak/manifest"
  echo "shared-skills-snapshot" >>"$bak/manifest"
  say "Undo with: $0 --restore $stamp"

  # Older installs linked the machine manifest into this repository. Preserve
  # its contents if readable; the old tracked file disappears on upgrade.
  local manifest="$HOME/.apm/apm.yml" copy
  if [ -L "$manifest" ]; then
    if [ -f "$manifest" ]; then
      copy="$(mktemp "$HOME/.apm/apm.yml.XXXXXX")"
      cat "$manifest" >"$copy"
      mv -f "$copy" "$manifest"
    elif [ "$(readlink "$manifest")" = "$REPO/apm/apm.yml" ]; then
      unlink "$manifest"
    else
      die "cannot read the linked APM manifest: $manifest"
    fi
  fi

  local install_bundle=(apm install -g --target opencode "$SKILL_BUNDLE")
  APM_HOME="$HOME/.apm" "${install_bundle[@]}" --dry-run
  printf 'Install %s now? [y/N] ' "$SKILL_BUNDLE"
  read -r answer || answer=""
  if [ "$answer" = y ]; then
    APM_HOME="$HOME/.apm" "${install_bundle[@]}"
    validate_links "$BUNDLE" workflow-links.txt
    link_files "$BUNDLE" workflow-links.txt "$bak"
  else
    say "Skipped the skills and workflow links. Run '$0 --apply' again to install them."
  fi
}

check_links() {
  local src dst st
  while read -r src dst; do
    st="$(state "$1/$src" "$HOME/$dst")"
    [ "$st" = ok ] && continue
    bad=1
    say "  $st  ~/$dst"
    if [ "$st" = file ]; then
      say "      Compare first: diff -ru $1/$src ~/$dst"
    fi
  done < <(entries "$2")
}

check() {
  local bad=0
  check_links "$REPO" links.txt
  check_links "$BUNDLE" workflow-links.txt
  if [ "$bad" = 0 ]; then say "All links OK."; else exit 1; fi
}

restore() {
  [ -n "${1:-}" ] || die "usage: $0 --restore <timestamp> (see: ls $BACKUP_ROOT)"
  local bak="$BACKUP_ROOT/$1" dst d
  [ -f "$bak/manifest" ] || die "no backup record in $bak"

  # Put the APM folders back as they were. The current ones move to apm-after/.
  local p paths
  if grep -qx apm-snapshot "$bak/manifest"; then
    paths="$LEGACY_APM_PATHS"
    if grep -qx shared-skills-snapshot "$bak/manifest"; then paths="$APM_PATHS"; fi
    for p in $paths; do
      if [ -e "$HOME/$p" ]; then
        mkdir -p "$(dirname "$bak/apm-after/$p")"
        mv "$HOME/$p" "$bak/apm-after/$p"
      fi
      if [ -e "$bak/apm-before/$p" ]; then
        mv "$bak/apm-before/$p" "$HOME/$p"
      fi
    done
    say "  restored APM folders (the replaced ones are in $bak/apm-after)"
  fi

  # Remove only links this install created.
  while read -r dst; do
    d="$HOME/$dst"
    case "$(readlink "$d" 2>/dev/null || true)" in
      "$REPO"/*|"$BUNDLE"/*) rm "$d" && say "  removed link ~/$dst" ;;
    esac
  done < <(sed -n 's/^link //p' "$bak/manifest")

  # Put the old files back, but never over something new.
  while read -r dst; do
    d="$HOME/$dst"
    if [ -e "$d" ] || [ -L "$d" ]; then
      say "  skipped ~/$dst: the path is in use"
      continue
    fi
    mv "$bak/$dst" "$d" && say "  restored ~/$dst"
  done < <(sed -n 's/^backup //p' "$bak/manifest")
}

case "${1:-}" in
  "")
    preflight
    plan
    ;;
  --apply)
    preflight
    apply
    ;;
  --check) check ;;
  --restore) restore "${2:-}" ;;
  *) die "usage: $0 [--apply | --check | --restore <timestamp>]" ;;
esac
