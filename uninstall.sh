#!/usr/bin/env bash
# Removes claude-statusline: unsets statusLine when it points at the script, then deletes the script.
# Uses $CLAUDE_CONFIG_DIR when set, ~/.claude otherwise.
set -eu

config=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
target="$config/statusline.sh"
settings="$config/settings.json"
stamp=$(date +%Y%m%d-%H%M%S)

in_use=""
if [ -f "$settings" ]; then
  if ! command -v jq >/dev/null 2>&1; then
    echo "jq is required to edit $settings: install it and run again," >&2
    echo "or remove statusLine from that file and delete $target by hand" >&2
    exit 1
  fi
  cur=$(jq -r '.statusLine.command // empty' "$settings")
  if [ "$cur" = 'bash ~/.claude/statusline.sh' ] || [ "$cur" = "bash '$target'" ]; then
    cp -p "$settings" "$settings.bak-$stamp"
    jq 'del(.statusLine)' "$settings" > "$settings.tmp-$$"
    cat "$settings.tmp-$$" > "$settings"
    rm -f "$settings.tmp-$$"
    echo "statusLine removed from settings.json (backup: $settings.bak-$stamp)"
  elif [ -n "$cur" ]; then
    echo "statusLine runs something else ($cur): left as is"
    case "$cur" in *statusline.sh*) in_use=1 ;; esac   # maybe the same script, called in another way
  fi
fi

# delete the script only if nothing runs it and it is ours (or a link left dangling by a deleted clone)
if [ -n "$in_use" ] && [ -e "$target" ]; then
  echo "$target left in place: statusLine may still run it"
elif [ -L "$target" ] && [ ! -e "$target" ]; then
  rm -f "$target" && echo "removed $target"
elif [ -e "$target" ] && grep -q 'domvsca/claude-statusline' "$target" 2>/dev/null; then
  rm -f "$target" && echo "removed $target"
fi

if ls "$settings".bak-* >/dev/null 2>&1; then
  echo "earlier settings are in $settings.bak-* if you want a previous status line back"
fi
