#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETTINGS="$ROOT/settings.nix"

bold() { printf '\033[1m%s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m%s\033[0m\n' "$*" >&2; }

usage() {
  cat <<EOF
Usage: ./update.sh [options] [input...]

Updates flake inputs, shows what actually changed, then rebuilds.
With no input named, every input is updated.

Options:
  -n, --lock-only   Update flake.lock but do not rebuild
  -h, --help        Show this help

Examples:
  ./update.sh                 # update everything, then switch
  ./update.sh nixpkgs         # update only nixpkgs, then switch
  ./update.sh --lock-only     # refresh the lock, rebuild later
EOF
}

LOCK_ONLY=0
INPUTS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n | --lock-only) LOCK_ONLY=1; shift ;;
    -h | --help) usage; exit 0 ;;
    -*) echo "error: unknown option $1" >&2; usage >&2; exit 1 ;;
    *) INPUTS+=("$1"); shift ;;
  esac
done

if [[ ! -f "$SETTINGS" ]]; then
  echo "error: $SETTINGS not found — run ./setup.sh first" >&2
  exit 1
fi

# Nix builds from git-tracked content only. An untracked file under config/ is
# invisible to the build even though it exists on disk, which shows up as a
# confusing "module not found" at runtime rather than a build error.
check_untracked() {
  local -a untracked=()
  mapfile -d '' -t untracked < <(
    git -C "$ROOT" ls-files --others --exclude-standard -z -- \
      config modules hosts home flake.nix 2>/dev/null || true
  )

  if [[ ${#untracked[@]} -gt 0 ]]; then
    warn "These files are untracked and will NOT be part of the build:"
    printf '  %s\n' "${untracked[@]}" >&2
    echo >&2

    if [[ -t 0 ]]; then
      read -r -p "Stage them with 'git add' now? [y/N]: " reply
      if [[ "$reply" == [yY]* ]]; then
        git -C "$ROOT" add -- "${untracked[@]}"
        bold "Staged."
      else
        warn "Continuing without them."
      fi
    else
      warn "Run 'git add' on them first if they are meant to be included."
    fi
  fi
}

check_untracked

HOSTNAME="$(nix eval --impure --expr "(import \"$SETTINGS\").hostname" --raw)"

bold "Updating flake inputs${INPUTS[*]:+: ${INPUTS[*]}}"
LOCK_BEFORE="$(sha256sum "$ROOT/flake.lock" | cut -d' ' -f1)"
nix flake update --flake "$ROOT" "${INPUTS[@]}"
LOCK_AFTER="$(sha256sum "$ROOT/flake.lock" | cut -d' ' -f1)"

if [[ "$LOCK_BEFORE" == "$LOCK_AFTER" ]]; then
  bold "flake.lock is unchanged — inputs were already current."
  [[ "$LOCK_ONLY" -eq 1 ]] && exit 0
fi

if [[ "$LOCK_ONLY" -eq 1 ]]; then
  echo
  bold "Lock updated. Rebuild when ready:"
  echo "  ./rebuild.sh"
  exit 0
fi

echo
bold "Building .#$HOSTNAME"
NEW_SYSTEM="$(DOTFILES_SETTINGS="$SETTINGS" nix build \
  "$ROOT#nixosConfigurations.$HOSTNAME.config.system.build.toplevel" \
  --impure --no-link --print-out-paths)"

echo
bold "Package changes vs the running system"
CLOSURE_DIFF="$(nix store diff-closures /run/current-system "$NEW_SYSTEM" 2>/dev/null || true)"
if [[ -n "$CLOSURE_DIFF" ]]; then
  echo "$CLOSURE_DIFF"
else
  echo "  none — no package versions changed."
fi

echo
if [[ -t 0 ]]; then
  read -r -p "Switch to this system now? [Y/n]: " reply
  [[ "$reply" == [nN]* ]] && { bold "Not switching. Run ./rebuild.sh when ready."; exit 0; }
fi

exec "$ROOT/rebuild.sh"
