#!/bin/sh
#
# test/rr.sh
#
# round robin: 3 servers and 9 clients. clients 1, 4 and 7 stay on for 300 s,
# the others ping for 2 s and are gone before the next one starts. rr hands
# servers out in turn without looking at their load, so every long client lands
# on pong 4001 and it ends with 3 clients while the others have none.
#
# test/lc.sh runs the same clients with least connections.
#
# it runs in stages and waits for enter between them. servers start $SGAP
# seconds apart (0.5 by default) and clients $GAP seconds apart (3 by default),
# so each one is up before the next.
#
# watch it live with: scripts/live.sh 9 3 test/rr.sh

root=$(cd "$(dirname "$0")/.." && pwd)
. "$root/scripts/lib.sh"

gap=${GAP:-3}
sgap=${SGAP:-0.5}

start rr
pause

for i in 1 2 3; do
  server "$i"
  sleep "$sgap"
done
pause

for i in 1 2 3 4 5 6 7 8 9; do
  if [ $((i % 3)) -eq 1 ]; then t=300; else t=2; fi
  client "$i" "$t"
  sleep "$gap"
  echo "client $i ($t s) on $(on "$i")"
done

clients 9
pause
