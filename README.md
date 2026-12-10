# nba-infra

> **Archived 2026-12-10.** This repo held the compose and proxy glue for the NBA stack, and it had no live code. The live stack is `compose/desktop/nba` in the desktop-apps repo. Kafka was removed from all NBA repos.

[![CI](https://github.com/preston-bernstein/nba-infra/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/preston-bernstein/nba-infra/actions/workflows/ci.yml?query=branch%3Amain) [![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

Infra glue for the NBA stack. Tracks Compose, proxy, env templates, and ops docs. Portfolio repo.

## Status

- Docs exist. Local/prod Compose, env template, and local proxy config are present. Scripts are in `scripts/`.

## Topology

- Proxy routes only `/api/*` to the Node API.
- Go feed and Python predictor stay private on the Docker network.
- Frontend stays static on its host.

## Event backbone (Kafka)

A single-broker Kafka (KRaft, no ZooKeeper) carries `game.updated` events. The Go service publishes them. The Node API and the Python predictor each read them in their own consumer group. Bad messages go to a dead-letter topic.

```mermaid
flowchart LR
  G[go-feed<br/>Go poller] -- "game.updated<br/>key = game id, 3 partitions" --> K[(kafka)]
  K -- group bff --> B[api<br/>read model + SSE]
  K -- group predictor --> P[predictor-consumer<br/>prediction ledger]
  B -. bad message .-> D[(game.updated.dlq)]
  P -. bad message .-> D
```

The event schema, the DLQ format, how to inspect lag, how to reset offsets, a real lag capture, and what this setup does not cover are in [kafka/README.md](kafka/README.md). Notes for interviews are in [kafka/NOTES.md](kafka/NOTES.md).

## How to work

- Keep configs explicit: ports, service names, env vars.
- Do not expose private services.
- Public docs in this repo cover deployment and roadmap.
- `scripts/up.sh` builds `api/dist` when missing. It runs `npx nx docker:build @nba-analytics-hub/api --skip-nx-cache` in `../nba-analytics-hub` with `NX_ISOLATE_PLUGINS=false` and `NX_DAEMON=false`. Use Node 20 and ensure `api/package.json` includes runtime deps (`@nba-analytics-hub/data-access`, `@nba-analytics-hub/testing`).
- `scripts/up.sh` runs `npx nx reset` and retries once if the API build fails.
- `scripts/up.sh` regenerates `api/dist/package-lock.json` when missing or identical to the root lockfile. Set `SKIP_LOCKFILE_FIX=1` to skip.
- Set `SKIP_API_BUILD=1` to skip the prebuild, `FORCE_API_BUILD=1` to rebuild, or `API_ROOT=/path/to/nba-analytics-hub` to override the repo path. If an old API image is cached, remove it and rebuild compose.
- Predictor data/model live in volumes at `/work/data_cache` and `/work/artifacts`. Override with `PREDICTOR_DATA_CACHE=/path` and `PREDICTOR_ARTIFACTS=/path`.
- `scripts/up.sh` seeds predictor assets when missing. Set `SKIP_PREDICTOR_SEED=1` to skip or use `PREDICTOR_SEED_OFFLINE=1` / `./scripts/up.sh --offline` to seed from fixtures.
- API env for internal services: `GAMES_SERVICE_URL=http://go-feed:4000`, `PREDICTOR_SERVICE_URL=http://predictor:5000`.

## Files

- `docker-compose.yml` (local; also the shared base for prod), `docker-compose.prod.yml` (VPS/prod override — invoke together: `docker compose -f docker-compose.yml -f docker-compose.prod.yml ...`)
- `kafka/` (event contract, JSON Schema, notes), `.env.example` (no secrets)
- `Caddyfile` (local `:80`, plus `DOMAIN`-based HTTPS in prod — mounted into `docker-compose.prod.yml`)
- `scripts/` (`up.sh`, `down.sh`, `logs.sh`, `deploy-vps.sh`, `check-no-leaked-hosts.sh`)
- `scripts/check-no-leaked-hosts.sh` fails if a literal private-range (RFC 1918) IPv4 address shows up in a tracked file. Set `OPSEC_FORBIDDEN_LITERALS` (comma-separated) to also ban specific real host aliases — unset by default, so this stays green on forks. Self-tested by `scripts/test-check-no-leaked-hosts.sh`; both run in CI.
- `DEPLOYMENT.md`, `ROADMAP.md`, `LICENSE`, `CODEOWNERS`
- Repos: Node API `../nba-analytics-hub/api` (Dockerfile), Go feed `../nba-data-service` (Dockerfile), Predictor `../nba-predictor` (Dockerfile.dev)
- Volumes: Go snapshots use named volume `go-data` at `/app/data` and run as root; predictor prod uses cache/artifact volumes.
- Predictor: Compose runs uvicorn (`src.service.app:app` on 5000). Keep the command in sync with the predictor repo if it changes.
