#!/bin/sh
#
# scripts/run.sh
#
# starts the whole system for running clients by hand (scripts/clients.sh):
# table, monitor, loadb with the given policy and n pongs on ports 4001..,
# each restarted when it dies. see scripts/lib.sh.
#
# runs until interrupted, then stops everything.
#
# usage: scripts/run.sh <servers> <lc|rr>

usage () {
  echo "usage: scripts/run.sh <servers> <lc|rr>" >&2
  exit 2
}

[ $# -eq 2 ] || usage

n=$1
policy=$2

case $n in '' | *[!0-9]*) usage ;; esac
case $policy in lc | rr) ;; *) usage ;; esac

root=$(cd "$(dirname "$0")/.." && pwd)
. "$root/scripts/lib.sh"

start "$policy"

i=1
while [ "$i" -le "$n" ]; do
  server "$i"
  i=$((i + 1))
done

say "$n servers, policy $policy, loadb on $ip:3032"

wait
