#!/bin/sh
#
# test/serverspawn.sh
#
# a server joining late, with least connections: 2 servers and 6 clients of
# 300 s. clients 1-3 split between pong 4001 (2) and 4002 (1). then pong 4003
# starts, enrolls on monitor and is marked up. clients 4-6 then show the new
# server being used: 4 goes to 4003, the one with no conns, 5 to 4002 and 6 to
# 4003, ending with 2 clients per server.
#
# test/serverfail.sh ends the same way, with a recovered server instead.
#
# it runs in stages and waits for enter between them. servers start $SGAP
# seconds apart and clients $GAP seconds apart (0.5 by default for both), so
# each one is up before the next.
#
# watch it live with: scripts/live.sh 6 3 test/serverspawn.sh

root=$(cd "$(dirname "$0")/.." && pwd)
. "$root/scripts/lib.sh"

gap=${GAP:-0.5}
sgap=${SGAP:-0.5}

start lc
pause

for i in 1 2; do
  server "$i"
  sleep "$sgap"
done
pause

for i in 1 2 3; do
  client "$i" 300
  sleep "$gap"
  echo "client $i on $(on "$i")"
done

clients 3
pause

server 3
sleep "$sgap"
pause

for i in 4 5 6; do
  client "$i" 300
  sleep "$gap"
  echo "client $i on $(on "$i")"
done

clients 6
pause
