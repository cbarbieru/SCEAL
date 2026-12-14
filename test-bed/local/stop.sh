#!/bin/sh
# Stops the dapp, then the L1 session that owns $L1_NETWORK.
# ./stop.sh          keep the MongoDB data (the L1 is always removed, so the next start is a new chain)
# ./stop.sh --clean  also remove the MongoDB volume and clean the L1 session
. "$(dirname "$0")/env.sh"

clean=0; [ "${1:-}" = "--clean" ] && clean=1

if [ "$clean" = 1 ]; then docker compose down -v; else docker compose down; fi

# builder-playground names its compose project after the session, so find it from the network.
sessions=$(docker ps -a --filter "network=$L1_NETWORK" \
    --format '{{.Label "com.docker.compose.project"}}' | grep -v '^sceal-local$' | sort -u || true)
for s in $sessions; do
    if [ "$clean" = 1 ]; then builder-playground clean "$s"; else builder-playground stop "$s"; fi
done
[ -z "$sessions" ] && echo "No L1 session found on network '$L1_NETWORK'."
exit 0
