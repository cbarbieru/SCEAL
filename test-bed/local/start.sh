#!/bin/sh
# Starts the vanilla L1 (builder-playground fork) and then the demo-voting-dapp on top of it.
. "$(dirname "$0")/env.sh"

if docker network inspect "$L1_NETWORK" >/dev/null 2>&1; then
    echo "L1 network '$L1_NETWORK' already exists, reusing the running L1 session."
else
    echo "Starting L1 (builder-playground start l1 --network $L1_NETWORK ${L1_FLAGS:-})..."
    # shellcheck disable=SC2086
    builder-playground start l1 --network "$L1_NETWORK" --detached ${L1_FLAGS:-}
fi

echo "Waiting for the L1 RPC at $L1_HOST_RPC..."
i=0
until curl -sf -H 'Content-Type: application/json' \
        -d '{"jsonrpc":"2.0","id":1,"method":"eth_blockNumber","params":[]}' "$L1_HOST_RPC" >/dev/null; do
    i=$((i + 1))
    [ "$i" -ge 60 ] && { echo "error: L1 RPC not reachable after 5 minutes" >&2; exit 1; }
    sleep 5
done

echo "Starting demo-voting-dapp (mongodb, be, fe)..."
if [ "${NO_BUILD:-0}" = "1" ]; then
    docker compose up -d --pull always
else
    docker compose up -d --build
fi

cat <<MSG

Up. Frontend: http://localhost:${FE_PORT:-3030}   Backend: http://localhost:${BE_PORT:-8080}   L1 RPC: $L1_HOST_RPC
Follow the contract deploy and seeding with: docker compose logs -f be
MSG
