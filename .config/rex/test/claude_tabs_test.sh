#!/usr/bin/env bash
# Tests ../claude-tab and ../claude-tabs-retire.lua against a Rex server of
# their own. The server listens on a socket in a temporary directory, keeps its
# state there, and restores no sessions, so the tests do not touch the server
# of the running Rex app. Run them with `mise run test-rex`.
set -euo pipefail

here=$(cd -- "$(dirname -- "$0")" && pwd)
rex_dir=$(dirname -- "$here")
tmp=$(mktemp -d)

rex server run --listen "unix://$tmp/server.sock" --state-dir "$tmp/state" \
  --restore=false --config /dev/null >"$tmp/server.log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null; wait "$server" 2>/dev/null; rm -rf "$tmp"' EXIT

export REX_SERVER="unix://$tmp/server.sock"
unset REX_BLOCK REX_SESSION REX_CLIENT
for _ in $(seq 50); do
  rex ls >/dev/null 2>&1 && break
  sleep 0.1
done

failed=0
passed=0

eq() {
  if [ "$2" = "$3" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    printf 'FAIL %s\n  got:  %s\n  want: %s\n' "$1" "$2" "$3"
  fi
}

# Like eq, but runs a command until it prints what is wanted, for at most five
# seconds, because the retire script changes the tabs at its own pace. Rex has
# no event that `rex wait` can wait for when a label changes.
eventually() {
  local name=$1 want=$2 got
  shift 2
  for _ in $(seq 50); do
    got=$("$@") || true
    [ "$got" = "$want" ] && break
    sleep 0.1
  done
  eq "$name" "$got" "$want"
}

# The labels of the windows of a session, one per line.
labels() {
  rex window ls --session "$1" --json | jq --raw-output '.windows[].label'
}

# The number of windows in a session whose label matches a regex.
count_labels() {
  labels "$1" | grep --count "$2"
}

# Waits for a window to close, and prints "closed" when it does. rex wait exits
# with 3 when the window had closed already.
closed() {
  local status=0
  rex wait "$1" --session "$2" --for 5s >/dev/null 2>&1 || status=$?
  if [ "$status" = 0 ] || [ "$status" = 3 ]; then
    echo closed
  fi
}

# Opens a tab, waits for its command to end, and prints its window ID.
finished_tab() {
  local session=$1 label=$2 focus=$3 created
  created=$(rex window new "$label" --session "$session" --keep-open \
    --focus="$focus" --json -- /bin/sh -c true)
  rex wait "$(jq --raw-output '.block_ids[0]' <<<"$created")" --for 5s >/dev/null
  jq --raw-output '.window_id' <<<"$created"
}

rex new main >/dev/null
rex new other >/dev/null

# claude-tab runs in a pane of the session it opens its tab in.
REX_BLOCK=$(rex window ls --session main --json | jq --raw-output '.windows[0].focused_block_id')
export REX_BLOCK

# claude-tab starts the retire script unless pgrep finds it running. This pgrep
# always finds it, so that only the tests below run the retire script.
mkdir "$tmp/bin"
printf '#!/bin/sh\nexit 0\n' >"$tmp/bin/pgrep"
chmod +x "$tmp/bin/pgrep"
# The tab's shell evaluates `mise env`. This mise exports one variable.
printf '#!/bin/sh\necho export CLAUDE_TAB_FROM_MISE=yes\n' >"$tmp/bin/mise"
chmod +x "$tmp/bin/mise"
claude_tab() {
  PATH="$tmp/bin:$PATH" "$rex_dir/claude-tab" "$@"
}

# claude-tab ------------------------------------------------------------------

status=0
output=$(claude_tab 'echo hello from the tab; exit 3') || status=$?
eq "claude-tab exits with the status of the command" "$status" 3
eq "claude-tab prints the output of the command" \
  "$(grep --count 'hello from the tab' <<<"$output")" 1
eq "claude-tab marks the tab with the exit status" \
  "$(labels main | grep --count '^🔴 exit 3 Claude: echo hello from the tab; exit 3$')" 1

claude_tab true >/dev/null
eq "claude-tab marks a tab that succeeds" \
  "$(labels main | grep --count '^🟢 Claude: true$')" 1

eq "claude-tab gives the command mise's environment" "$(claude_tab 'printenv CLAUDE_TAB_FROM_MISE')" "yes"

output=$(claude_tab 'echo the body' 'Print the body')
eq "claude-tab leaves the header out of the output it prints" "$output" "the body"
header_block=$(rex window ls --session main --json |
  jq --raw-output '.windows[] | select(.label == "🟢 Claude: Print the body") | .focused_block_id')
eq "claude-tab names the tab after the description" \
  "$(labels main | grep --count '^🟢 Claude: Print the body$')" 1
eq "claude-tab starts the tab with the description, the directory, the command and a rule" \
  "$(rex capture -b "$header_block" --trim --unwrap | head -n 4)" \
  "$(printf 'Print the body\n%s\necho the body\n────────' "${PWD/#$HOME/~}")"

unset REX_BLOCK

# claude-tabs-retire.lua -------------------------------------------------------

# Start over with only the tabs below.
rex kill main other >/dev/null
rex new main >/dev/null
rex new other >/dev/null

in_main=$(finished_tab main "🟢 Claude: in main" false)
in_other=$(finished_tab other "🔴 exit 1 Claude: in other" false)
active=$(finished_tab main "🟢 Claude: active" true)

# It runs without REX_BLOCK, so it is not inside any session, as when the tab
# that started it has closed.
rex "do" --all "$rex_dir/claude-tabs-retire.lua" retirement_age_seconds=2 \
  --for 10s >"$tmp/retire.log" 2>&1 &
retire=$!

eventually "the retire script shows the minutes left in a finished tab" \
  1 count_labels main '^🟢 1m Claude: in main$'
eventually "the retire script counts down a finished tab in another session" \
  1 count_labels other '^🔴 exit 1 1m Claude: in other$'
# One check counts down every tab, so the active tab has been checked too.
eq "the retire script does not count down the active tab" \
  "$(count_labels main '^🟢 Claude: active$')" 1

eq "the retire script closes a finished tab" \
  "$(closed "$in_main" main)" closed
eq "the retire script closes a finished tab in another session" \
  "$(closed "$in_other" other)" closed
eq "the retire script keeps the active tab" \
  "$(count_labels main '^🟢 Claude: active$')" 1
kill "$retire"
wait "$retire" || true

# Once the active tab is no longer active, it is closed, and the script stops
# by itself because no finished tab is left.
rex focus --session main 1 >/dev/null
SECONDS=0
status=0
rex "do" --all "$rex_dir/claude-tabs-retire.lua" retirement_age_seconds=1 \
  --for 10s >>"$tmp/retire.log" 2>&1 || status=$?
eq "the retire script stops by itself without an error" "$status" 0
eq "the retire script stops before its time runs out" \
  "$([ "$SECONDS" -lt 8 ] && echo yes || echo "no, after $SECONDS s")" yes
eq "the retire script closes a tab that is no longer active" \
  "$(rex window ls --session main --json | jq --arg id "$active" '[.windows[] | select(.window_id == $id)] | length')" 0

# A session whose Claude has ended keeps only its finished tab, which is then
# its active tab. Rex can't tell whether I look at it, so the active tab keeps
# its time only for a while, and closing it closes the session.
rex new lone >/dev/null
lone_shell=$(rex window ls --session lone --json | jq --raw-output '.windows[0].window_id')
finished_tab lone "🟢 Claude: lone" true >/dev/null
rex window close --session lone "$lone_shell" >/dev/null
SECONDS=0
rex "do" --all "$rex_dir/claude-tabs-retire.lua" retirement_age_seconds=1 \
  max_active_seconds=2 --for 10s >>"$tmp/retire.log" 2>&1 || true
eq "the retire script closes the session of a lone active tab" \
  "$(rex ls --json | jq '[.sessions[] | select(.label == "lone")] | length')" 0
eq "the retire script keeps the active tab for a while" \
  "$([ "$SECONDS" -ge 2 ] && echo yes || echo "no, closed after $SECONDS s")" yes

echo "$passed passed, $failed failed"
if [ "$failed" -gt 0 ]; then
  echo "--- retire script output:"
  cat "$tmp/retire.log"
  exit 1
fi
