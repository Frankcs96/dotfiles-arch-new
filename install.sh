#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
root=$(pwd -P)
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
monitors=$HOME/.config/hypr/monitors.lua

usage() { echo "Usage: $0 [install|diff|uninstall] [--dry-run]"; }
action=
dry=false
for arg in "$@"; do
  case $arg in
    -h|--help) usage; exit 0 ;;
    --dry-run) dry=true ;;
    install|diff|uninstall)
      if [[ -n $action ]]; then usage >&2; exit 2; fi
      action=$arg ;;
    *) usage >&2; exit 2 ;;
  esac
done
if [[ $action == diff ]]; then dry=true; fi

# Include new files before their first commit, but skip ignored files.
listing=$(mktemp)
trap 'rm -f -- "$listing"' EXIT
git ls-files -z --cached --others --exclude-standard -- home/ > "$listing"

paths=()
sources=()
unchanged=0
conflicts=0
while IFS= read -r -d '' src; do
  source_path=$root/$src
  # The index can still contain files removed from the working tree.
  [[ -f $source_path || -L $source_path ]] || continue
  dest=${src#home/}
  case $dest in
    .local/share/*) path=${data%/}/${dest#.local/share/} ;;
    *) path=$HOME/$dest ;;
  esac

  if [[ $action != uninstall && ! -e $source_path ]]; then
    echo "Missing source: $source_path" >&2
    exit 1
  fi
  if [[ -L $path && $(readlink -- "$path") == "$source_path" ]]; then
    if [[ $action != uninstall ]]; then
      ((++unchanged))
      continue
    fi
  elif [[ $action == uninstall ]]; then
    continue
  elif [[ -e $path || -L $path ]]; then
    echo "Conflict $path"
    ((++conflicts))
    continue
  fi
  paths+=("$path")
  sources+=("$source_path")
done < "$listing"
rm -f -- "$listing"
trap - EXIT

if (( conflicts )) && ! "$dry"; then
  echo "Resolve conflicting paths before installing." >&2
  exit 1
fi

created=0
removed=0
label=Symlinks
if "$dry"; then label+=' (preview)'; fi
for i in "${!paths[@]}"; do
  path=${paths[i]}
  if [[ $action == uninstall ]]; then
    if "$dry"; then
      echo "Would remove $path"
    else
      echo "Remove $path"
      unlink -- "$path"
    fi
    ((++removed))
  else
    if "$dry"; then
      echo "Would create $path"
    else
      echo "Create $path"
      mkdir -p -- "${path%/*}"
      ln -sT -- "${sources[i]}" "$path"
    fi
    ((++created))
  fi
done

summary="$label: $unchanged unchanged, $created created, $removed removed"
if (( conflicts )); then summary+=", $conflicts conflicting"; fi
echo "$summary"
[[ $action == uninstall ]] && exit 0
if [[ ! -e $monitors && ! -L $monitors ]]; then
  echo "Seed $monitors"
  if ! "$dry"; then cp home/.config/hypr/monitors.example.lua "$monitors"; fi
fi
echo "Generate all themes"
if ! "$dry"; then exec bash theme/apply.sh; fi
