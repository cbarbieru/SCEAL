# Local test bed

Runs the [demo voting dapp](../../demo-voting-dapp) (MongoDB, backend, frontend) on a single machine, on top of a vanilla L1 devnet started by the [builder-playground fork](../builder-playground). The L1 is reth, lighthouse beacon and validator, and the in-memory mev-boost-relay. It has no PBS, no external builder and no ERC-4337 bundler.

It runs on Docker: Docker Desktop on macOS or Docker Engine on Linux.

```
 builder-playground compose project        sceal-local compose project
┌───────────────────────────────────┐     ┌──────────────────────────────────┐
│ el (reth)  :8545 ─────────────────┼──l1─┼─ be :8080 ── mongodb              │
│ beacon, validator, mev-boost-relay│ net │   │                               │
└───────────────────────────────────┘     │  fe :3030 (proxies /api → be)     │
                                          └──────────────────────────────────┘
```

The L1 keeps its own compose project, managed by `builder-playground`. This test bed does not change the fork. Its `docker-compose.yml` joins the L1's network as an `external` network, and the backend reaches the chain at `http://el:8545`. The chain ID is 1337. The backend signs with dev account #0 (`0xac09…ff80`), which the L1 genesis prefunds.

## Prerequisites

1. **Docker**: Docker Desktop on macOS, or Docker Engine with the Compose plugin on Linux. Give it at least 4 CPUs and 8 GiB of memory, enough for the L1 and the dapp together.
2. **builder-playground built from the fork**, not the upstream installer, which installs flashbots' build:
   ```bash
   git submodule update --init test-bed/builder-playground
   cd test-bed/builder-playground && go install .
   ```

## Run

```bash
cd test-bed/local
cp .env.example .env            # optional, all values have defaults
./start.sh
```

`start.sh`:
1. Checks that Docker is running and `builder-playground` is on `PATH`.
2. Runs `builder-playground start l1 --network sceal-local-l1 --detached`, unless that network already exists.
3. Waits until the L1 RPC answers on `http://localhost:8545`.
4. Runs `docker compose up -d --build`.

The backend's entrypoint then deploys `Vote.sol` (it retries while the chain warms up), creates the voters and seeds today's election.

The L1 makes a block every 12 s, so the backend takes about 2 minutes after start to fund its 10 sender wallets. The first vote waits for that. For faster blocks, set `L1_FLAGS="--block-time 2s"` in `.env` before the first start; changing it later needs `./stop.sh --clean`, because it creates a new chain.

| What | Where |
|---|---|
| Frontend | http://localhost:3030 |
| Backend API | http://localhost:8080 |
| L1 RPC (host) | http://localhost:8545 |
| L1 RPC (from containers) | http://el:8545 |
| Voter CSVs for `load-online-voting` | `./output` |

```bash
docker compose logs -f be                  # contract deploy, seeding, server
builder-playground logs el                 # L1 execution client
```

To use the published images instead of building locally, set `BE_IMAGE` and `FE_IMAGE` in `.env` (see `.env.example`) and run `NO_BUILD=1 ./start.sh`.

## Stop

```bash
./stop.sh            # stop the dapp and remove the L1; keep the MongoDB data
./stop.sh --clean    # also remove the MongoDB volume and clean the L1 session
```

builder-playground removes the L1's containers and network on every stop, so each start creates a new chain and the backend deploys the contract again. With a plain `./stop.sh`, MongoDB still holds the previous votes, so voters who already voted get "already voted" even though the new chain has no record of their vote. Use `--clean` for a fully fresh run.
