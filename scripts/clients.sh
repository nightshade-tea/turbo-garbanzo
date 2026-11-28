#!/bin/sh
#
# scripts/clients.sh
#
# simulates m clients connecting to loadb on $LB (127.0.0.1 by default). they
# start $GAP seconds apart (0.2 by default) and run in parallel, each sending
# one ping per second for k seconds. with random, each one runs for a random
# 1..k seconds instead, so connections have different lengths.
#
# each client writes its output to log/client-<i>.log. at the end, prints how
# many clients and pings each server got.
#
# usage: scripts/clients.sh <m> <k> [random]

usage () {
  echo "usage: scripts/clients.sh <m> <k> [random]" >&2
  exit 2
}

case $# in
  2) ;;
  3) [ "$3" = random ] || usage ;;
  *) usage ;;
esac

m=$1
k=$2
random=${3:-}

for x in "$m" "$k"; do
  case $x in '' | *[!0-9]*) usage ;; esac
done

root=$(cd "$(dirname "$0")/.." && pwd)
bin=$root/debug/bin
log=$root/log
lb=${LB:-127.0.0.1}
gap=${GAP:-2}

mkdir -p "$log"
rm -f "$log"/client-*.log

i=1
while [ "$i" -le "$m" ]; do
  if [ -n "$random" ]; then
    seed=$(($(date +%s) + i))
    t=$(awk -v s="$seed" -v k="$k" 'BEGIN { srand (s); print int (rand () * k) + 1 }')
  else
    t=$k
  fi

  echo "client $i: $t s" >&2
  stdbuf -oL "$bin/ping" "$lb" 3032 "$t" > "$log/client-$i.log" 2>&1 &
  sleep "$gap"
  i=$((i + 1))
done

wait

echo "clients per server (first reply):"
for f in "$log"/client-*.log; do
  grep -m 1 '^pong from' "$f" | awk '{ sub (/:$/, "", $3); print $3 }'
done | sort | uniq -c

echo "pings per server:"
grep -h '^pong from' "$log"/client-*.log | awk '{ sub (/:$/, "", $3); print $3 }' \
  | sort | uniq -c

echo "failed clients: $(grep -L 'min/avg/max' "$log"/client-*.log | wc -l | tr -d ' ')"
