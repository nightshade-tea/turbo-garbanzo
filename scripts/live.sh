#!/bin/sh
#
# scripts/live.sh
#
# opens a tmux session with everything on one screen: a shell that runs the
# given command (a test, or run.sh and clients.sh by hand), and one pane per
# log, following it live: loadb, table, monitor, the supervisor (run.log), one
# per client and one per pong. <clients> and <servers> say how many client and
# pong panes to open, so they should match what the command starts.
#
# when a log is deleted or replaced, like when a test wipes log/ and starts
# again, its pane clears and follows the new file.
#
# ctrl-b X clears every pane. detach with ctrl-b d, close everything with
# ctrl-b : kill-session.
#
#   loadb    | table      | monitor
#   client 1 | supervisor | pong 4001
#   ...      | command    | ...
#
# usage: scripts/live.sh <clients> <servers> [command...]

usage () {
  echo "usage: scripts/live.sh <clients> <servers> [command...]" >&2
  exit 2
}

[ $# -ge 2 ] || usage

m=$1
n=$2
shift 2

for x in "$m" "$n"; do
  case $x in '' | *[!0-9]*) usage ;; esac
done

root=$(cd "$(dirname "$0")/.." && pwd)
s=lb

command -v tmux > /dev/null || {
  echo "live: tmux not found" >&2
  exit 1
}

mkdir -p "$root/log"
tmux kill-session -t "$s" 2> /dev/null

# follow $1 with tail -f, and start over on a clean pane once it is gone,
# has a new inode, or shrank
loop='
while :; do
  until [ -f "$1" ]; do sleep 0.2; done
  clear
  id=$(ls -i "$1")
  size=0
  tail -n +1 -f "$1" &
  t=$!
  while cur=$(ls -i "$1" 2> /dev/null) && [ "$cur" = "$id" ] \
    && n=$(wc -c < "$1" | tr -d " ") && [ "$n" -ge "$size" ]; do
    size=$n
    sleep 0.5
  done
  kill $t
  wait $t 2> /dev/null
done'

# split pane $1 with split-window flags $2 and follow log/$4.log in the new
# pane, titled $3. prints the new pane's id.
pane () {
  p=$(tmux split-window -t "$1" $2 -c "$root" -P -F '#{pane_id}' \
    "sh -c '$loop' sh log/$4.log")
  tmux select-pane -t "$p" -T "$3"
  echo "$p"
}

# stack k panes in a column of equal height, starting from pane $1, which
# follows log/$3-$4.log, then $3-$(($4 + 1)) and so on. titles are "$2 <i>".
column () {
  p=$1 title=$2 file=$3 first=$4 k=$5 i=2
  while [ "$i" -le "$k" ]; do
    p=$(pane "$p" "-v -l $(((k - i + 1) * 100 / (k - i + 2)))%" \
      "$title $((first + i - 1))" "$file-$((first + i - 1))")
    i=$((i + 1))
  done
}

tmux new-session -d -s "$s" -c "$root" -x 240 -y 60
tmux set-option -t "$s" pane-border-status top
tmux set-option -t "$s" pane-border-format ' #{pane_title} '

cmd=$(tmux display -p -t "$s" '#{pane_id}')
tmux select-pane -t "$cmd" -T command

# top row
loadb=$(pane "$cmd" "-v -b -l 33%" loadb loadb)
table=$(pane "$loadb" "-h -l 67%" table table)
pane "$table" "-h -l 50%" monitor monitor > /dev/null

# bottom rows: clients | supervisor over command | pongs
cols=1
[ "$m" -gt 0 ] && cols=$((cols + 1))
[ "$n" -gt 0 ] && cols=$((cols + 1))

if [ "$m" -gt 0 ]; then
  c=$(pane "$cmd" "-h -b -l $((100 / cols))%" "client 1" client-1)
  column "$c" client client 1 "$m"
  cols=$((cols - 1))
fi

if [ "$n" -gt 0 ]; then
  p=$(pane "$cmd" "-h -l $((100 / cols))%" "pong 4001" pong-4001)
  column "$p" pong pong 4001 "$n"
fi

pane "$cmd" "-v -b -l 50%" supervisor run > /dev/null

tmux select-pane -t "$cmd"

# ctrl-b X: wipe screen and scrollback of every pane, redraw the prompt
tmux bind-key X run-shell "tmux list-panes -s -t $s -F '##{pane_id} ##{pane_tty}' \
  | while read p tty; do printf '\033[H\033[2J' > \$tty; tmux clear-history -t \$p; done; \
  tmux send-keys -t $cmd C-l"

[ $# -gt 0 ] && tmux send-keys -t "$cmd" "$*" Enter

if [ -n "$TMUX" ]; then
  tmux switch-client -t "$s"
else
  tmux attach -t "$s"
fi
