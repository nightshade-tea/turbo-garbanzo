#!/bin/sh
#
# scripts/lib.sh
#
# helpers shared by scripts/run.sh and the tests in test/, sourced with
# `. scripts/lib.sh` after setting $root to the project root.
#
# everything runs on $IP (127.0.0.1 by default) from the debug build, so state
# changes get logged, and each program logs to log/<prog>.log. servers are
# pongs on ports 4001.., each under a supervisor loop that starts it again
# $DELAY seconds (2 by default) after it dies. the new pong enrolls on monitor
# with the same ip:port, so it gets its old key back and monitor marks it up
# again in table. this is how failed servers recover.
#
#   start <lc|rr>     build, start table, monitor and loadb with the policy
#   server <i>        start pong 400<i> and wait until monitor marks it up
#   client <i> <k>    start client <i>, pinging for <k> seconds
#   kill_server <i>   kill pong 400<i>, its supervisor restarts it
#   ups <i> <c>       wait until monitor marked pong 400<i> up <c> times
#   on <i>            the server client <i> got its last pong from
#   clients <m>       where clients 1..<m> are, and how many run per server
#   pause             wait for enter
#   stop              stop everything

bin=$root/debug/bin
log=$root/log
ip=${IP:-127.0.0.1}
delay=${DELAY:-2}
pids=

say () {
  echo "$*" | tee -a "$log/run.log" >&2
}

# wait until log/$1.log has a line matching $2
ready () {
  until grep -q "$2" "$log/$1.log" 2> /dev/null; do
    sleep 0.1
  done
}

pause () {
  printf 'press enter to continue ' >&2
  read -r _
}

stop () {
  trap - HUP INT TERM EXIT
  say "stopping"
  kill $pids 2> /dev/null
  for f in "$log"/pong-*.pid; do
    [ -f "$f" ] && kill "$(cat "$f")" 2> /dev/null
  done
  wait 2> /dev/null
  exit 0
}

start () {
  rm -rf "$log"
  mkdir -p "$log"

  make -s -C "$root" debug || exit 1

  trap stop HUP INT TERM EXIT

  "$bin/table" "$ip" 2>> "$log/table.log" &
  pids="$pids $!"
  ready table listening

  "$bin/monitor" "$ip" "$ip" 2>> "$log/monitor.log" &
  pids="$pids $!"
  ready monitor listening

  "$bin/loadb" "$ip" "$1" "$ip" 2>> "$log/loadb.log" &
  pids="$pids $!"
  ready loadb listening

  say "table, monitor and loadb up, policy $1"
}

# start pong on port $1, and again every time it dies
supervise () {
  trap 'exit 0' TERM

  while :; do
    "$bin/pong" "$ip" "$1" "$ip" 2>> "$log/pong-$1.log" &
    echo $! > "$log/pong-$1.pid"
    say "pong $1 up (pid $!)"
    wait $!
    say "pong $1 died, restarting in ${delay}s"
    sleep "$delay"
  done
}

server () {
  supervise $((4000 + $1)) &
  pids="$pids $!"
  ready monitor ":$((4000 + $1)) .* state up"
}

ups () {
  until [ "$(grep -c ":$((4000 + $1)) .* state up" "$log/monitor.log")" -ge "$2" ]; do
    sleep 0.1
  done
}

kill_server () {
  say "killing pong $((4000 + $1))"
  kill "$(cat "$log/pong-$((4000 + $1)).pid")"
}

# ping only flushes stdout at exit when it goes to a file, so line buffer it
client () {
  stdbuf -oL "$bin/ping" "$ip" 3032 "$2" > "$log/client-$1.log" 2>&1 &
  pids="$pids $!"
}

on () {
  grep '^pong from' "$log/client-$1.log" | tail -n 1 | awk '{ sub (/:$/, "", $3); print $3 }'
}

# a client is done once ping printed its min/avg/max line
finished () {
  grep -q 'min/avg/max' "$log/client-$1.log"
}

clients () {
  i=1
  while [ "$i" -le "$1" ]; do
    if finished "$i"; then
      echo "client $i done (was on $(on "$i"))"
    else
      echo "client $i on $(on "$i")"
    fi
    i=$((i + 1))
  done

  echo "running clients per server:"
  i=1
  while [ "$i" -le "$1" ]; do
    finished "$i" || on "$i"
    i=$((i + 1))
  done | sort | uniq -c
}
