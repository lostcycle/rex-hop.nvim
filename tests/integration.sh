#!/usr/bin/env bash
# Use a separate server, even when invoked from an existing Rex pane.
set -euo pipefail
unset REX_BLOCK REX_SESSION REX_CLIENT REX_SERVER
tmp=$(mktemp -d /tmp/rex-hop.XXXXXXXX)
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" XDG_DATA_HOME="$tmp/data"
endpoint="unix://$tmp/server.sock"
rex server run --listen "$endpoint" --state-dir "$tmp" --config "$PWD/rex.lua" \
  --restore=false --no-fs >"$tmp/server.log" 2>&1 &
pid=$!
cleanup() {
  kill "$pid" 2>/dev/null || true
  wait "$pid" || true
  if [[ $1 != 0 ]]; then cat "$tmp/server.log" >&2; fi
  rm -rf "$tmp"
}
trap 'cleanup $?' EXIT
client() { rex -S "$endpoint" --autostart=false --timeout 2s "$@"; }
until_ready() {
  for _ in {1..60}; do
    if "$@"; then return 0; fi
    sleep 0.1
  done
  echo "Timed out waiting for $*" >&2
  return 1
}
listening() { kill -0 "$pid" 2>/dev/null || exit 1; [[ -S "$tmp/server.sock" ]]; }
until_ready listening
focused() {
  client session inspect "$session" --json |
    jq -e --arg id "$1" '.windows[0].focused_block_id == $id' >/dev/null
}
for pair in 'right l' 'left h' 'above k' 'below j'; do
  read -r direction key <<< "$pair"
  created=$(client new --json --cwd "$PWD" --shell=none -- \
    "$(command -v nvim)" -u NONE -i NONE -n -c 'luafile plugin/rex-hop.lua' \
    -c "call writefile(['ready'], '$tmp/$key')")
  session=$(jq -er '.session_id' <<< "$created")
  editor=$(jq -er '.initial_windows[0].block_ids[0]' <<< "$created")
  until_ready test -f "$tmp/$key"
  target=$(client split -b "$editor" --split="$direction" --focus=false --json \
    --shell=none -- /bin/sleep 120 | jq -er '.block_ids[0]')
  focused "$editor"
  client send-key -b "$editor" "ctrl+$key"
  until_ready focused "$target"
  echo "Ctrl-$key focused the $direction pane"
done
