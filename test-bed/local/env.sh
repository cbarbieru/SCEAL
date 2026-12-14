# Sourced by start.sh / stop.sh: loads .env and checks the prerequisites (Docker, builder-playground).
set -eu
cd "$(dirname "$0")"

if [ -f .env ]; then
    set -a; . ./.env; set +a
fi
L1_NETWORK=${L1_NETWORK:-sceal-local-l1}
L1_HOST_RPC=${L1_HOST_RPC:-http://localhost:8545}
export L1_NETWORK

need() { command -v "$1" >/dev/null 2>&1 || { echo "error: '$1' not found on PATH ($2)" >&2; exit 1; }; }
need docker "install Docker Desktop (macOS) or Docker Engine with the Compose plugin (Linux)"
# `go install` puts the binary in $GOBIN or $GOPATH/bin, which is often not on PATH.
if ! command -v builder-playground >/dev/null 2>&1 && command -v go >/dev/null 2>&1; then
    gobin=$(go env GOBIN); PATH="${gobin:-$(go env GOPATH)/bin}:$PATH"; export PATH
fi
need builder-playground "cd ../builder-playground && go install ."
docker info >/dev/null 2>&1 || { echo "error: the Docker daemon is not running" >&2; exit 1; }
