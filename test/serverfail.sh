#!/bin/sh
#
# test/serverfail.sh
#
# server failure and recovery, with least connections: 3 servers and 6 clients
# of 300 s. clients 1-3 get one server each. then pong 4001 is killed: loadb
# moves client 1 to pong 4002 mid run without the client noticing, monitor
# marks 4001 down, and its supervisor restarts it, after which monitor marks it
# up again. clients 4-6 then show the recovered server being used: 4 and 5 go
# to 4001, the one with the fewest conns, and 6 to 4003, ending with 2 clients
# per server.
#
# test/serverspawn.sh ends the same way, with a new server instead.
#
# it runs in stages and waits for enter between them. servers start $SGAP
# seconds apart and clients $GAP seconds apart (0.5 by default for both), so
# each one is up before the next.
#
# watch it live with: scripts/live.sh 6 3 test/serverfail.sh

root=$(cd "$(dirname "$0")/.." && pwd)
. "$root/scripts/lib.sh"

gap=${GAP:-0.5}
sgap=${SGAP:-0.5}

start lc
pause

for i in 1 2 3; do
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

kill_server 1
ups 1 2
sleep "$sgap"
clients 3
pause

for i in 4 5 6; do
  client "$i" 300
  sleep "$gap"
  echo "client $i on $(on "$i")"
done

clients 6
pause
