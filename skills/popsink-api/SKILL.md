---
name: popsink-api
description: Talk to a Popsink data-plane instance through its REST API — exchange an organization API key for a token, then list, inspect, start/stop, backfill and monitor connectors, datamodels and subscriptions. Use whenever the user points at a Popsink URL (e.g. https://<tenant>.<region>.popsink.com), asks for the state of their pipelines, replication or sync, wants connector logs, throughput metrics or health, or wants to script anything against the Popsink API.
---

# Popsink API

Drive a Popsink deployment from the outside: **authenticate → discover →
call**. Every instance serves its own live OpenAPI schema, so the schema — not
this file — is the source of truth for request and response shapes.

## What you need

| | |
|---|---|
| **Instance URL** | The deployment's base URL, e.g. `https://<tenant>.<region>.popsink.com`. The API lives under `/api`. |
| **API key** | An organization API key, created in the **control plane** → `Dashboard` → `API keys` → `Create`. |

The key is shown **once, at creation** — it is never retrievable afterwards,
only a masked preview is. It starts with `psk_` and is granted access to a
chosen set of environments, each with a role (`admin` or `user`). A key only
works on the deployment that owns those environments.

Ask the user for both if they are not already in the environment:

```bash
export POPSINK_URL="https://<tenant>.<region>.popsink.com"
read -rs POPSINK_API_KEY && export POPSINK_API_KEY   # prompts, echoes nothing
```

`read -rs` rather than `export POPSINK_API_KEY="psk_..."`, so the key never
lands in shell history. Better still, have it come from wherever you already
keep secrets — `export POPSINK_API_KEY=$(op read ...)`, `pass`, `vault read`.

Never echo the key, never write it into a file, a script, a commit, a log line
or a ticket. If one shows up in output you are about to save or share, redact
it and say so.

## 1. Authenticate

Exchange the key for a short-lived bearer token:

```bash
curl -sS -X POST "$POPSINK_URL/api/auth/jwt/login-from-api-key" \
  -H 'Content-Type: application/json' \
  -d "{\"api_key\": \"$POPSINK_API_KEY\"}"
# -> {"access_token": "...", "refresh_token": "", "token_type": "bearer"}
```

Then send `Authorization: Bearer <access_token>` on every call.

Releases after 2026.11.26 also return `expires_in` (540 s), and accept the
standard OAuth2 client-credentials grant on the same endpoint
(`grant_type=client_credentials`, the key as `client_secret`, any `client_id`),
as a form body or as HTTP Basic — so an OAuth2 library can renew the token on
its own. Check the live schema to see which form an instance speaks.

Two things to know about this token:

- **It lasts 10 minutes.** Renew a minute early (`expires_in`, where present,
  is already a minute short) so you never send an expired token.
- **No refresh token is issued** (`refresh_token` is deliberately empty). That
  is by design: the key is only re-checked at exchange time, so forcing a
  re-exchange caps how long a revoked key keeps working. When you get a `401`,
  exchange the key again — do not try `/api/auth/jwt/refresh`.

`scripts/popsink` wraps all of this — it caches the token for `expires_in`
(9 minutes when the instance does not say), exchanges the key again when it
runs out, and retries once on `401`:

```bash
skills/popsink-api/scripts/popsink GET  /envs/
skills/popsink-api/scripts/popsink GET  '/datamodels/?state=error&size=100'
POPSINK_ALLOW_WRITE=1 skills/popsink-api/scripts/popsink POST /connectors/<connector-id>/stop
```

It needs `curl` and `jq`, and reads `POPSINK_URL` / `POPSINK_API_KEY` from the
environment. Prefer it over hand-rolled `curl`: the token dance stays in one
place, and neither the key, the token nor a request body is ever passed on a
command line, where a process list would expose it to every other user on the
machine.

Two refusals are deliberate:

- **Anything but `GET`/`HEAD` needs `POPSINK_ALLOW_WRITE=1`.** The guardrails
  below ask you to confirm state changes; this is what makes the ask
  enforceable. Set it on the single command you have just had confirmed — not
  once for the whole session.
- **A plaintext `http://` instance is refused** unless `POPSINK_ALLOW_INSECURE=1`
  says so out loud, because the key travels in the body of every exchange.

## 2. Discover before you call

The API evolves. Read the live schema rather than trusting memory:

```bash
curl -sS "$POPSINK_URL/api/openapi.json" | jq '.paths | keys'
curl -sS "$POPSINK_URL/api/openapi.json" \
  | jq '.paths["/datamodels/"].get.parameters[] | {name, in, required}'
```

`$POPSINK_URL/api/docs` is the same schema as a browsable Swagger UI, for the
user.

`reference/api-map.md` is a **snapshot** of the endpoint inventory, useful to
find the right area fast. Confirm the exact path, parameters and body against
the live schema before calling — a snapshot of a moving API is a hint, not a
contract.

## 3. The domain model

```
environment
  └── source connector          reads a source system (CDC or batch)
        └── datamodel           one per replicated table / topic
              └── subscription  delivery of that datamodel to one target
                    └── target connector   writes to the destination
```

- **Environment** (`env`) — the top-level scope. Nearly everything is filtered
  by it. A key may grant several.
- **Team** — a grouping inside an environment; many list endpoints take
  `team_id`.
- **Connector** — a source or a target. Types are listed by
  `GET /connector-types/`; each type also has its own credential-check and
  table-listing endpoints (`POST /<type>/check-credentials`,
  `POST /<type>/list-tables`).
- **Datamodel** — one replicated table/stream produced by a source connector.
  Has a `status` and a worker state: `live`, `error`, `paused`, `building`,
  `stopping`.
- **Subscription** — one datamodel delivered to one target connector. Carries
  the target table name, mapper/filter config, backfill and error-table
  settings.

Environment scoping works two ways, and mixing them up is the most common
mistake:

- Most list endpoints take an explicit **`env`** (or `env_id`) query parameter —
  always pass it when you know it.
- Endpoints that take no such parameter fall back to the principal's **active
  environment**, which for an API-key principal is parked on the first granted
  environment. Change it with `PATCH /users/me {"active_env_id": "<uuid>"}`.

## 4. Recipes

Paths below are relative to `$POPSINK_URL/api`. Trailing slashes are part of
the path — `/datamodels/`, not `/datamodels`. The snippets assume the helper is
reachable as `popsink`:

```bash
alias popsink="$PWD/skills/popsink-api/scripts/popsink"
```

**Find your footing**

```bash
popsink GET /users/me                 # who am I, and my active_env_id
popsink GET /envs/                    # environments this key can reach
popsink GET /config/deployment        # deployment id, mode, name
popsink GET /config/version           # data-plane release, chart version, worker images (newer releases)
popsink GET /healthchecks             # API liveness; also /healthchecks/db,
                                      # /broker, /schema-registry, /k8s,
                                      # /control-plane
```

**Inventory an environment** (`ENV` = an environment UUID)

```bash
popsink GET "/connectors/source-config?env_id=$ENV"     # source connectors
popsink GET "/connectors/target-config?env_id=$ENV"     # target connectors
popsink GET "/datamodels/?env=$ENV&size=100"            # replicated tables
popsink GET "/subscriptions/?env=$ENV&size=100"         # deliveries
```

Lists are paginated: `page` (from 1) and `size` (max **100**), returning
`{items, total, page, size, pages}`. Loop on `pages` — do not assume one page.

**Find what is broken**

```bash
popsink GET "/datamodels/?env=$ENV&state=error&size=100"
popsink GET "/datamodels/count-status"
popsink GET "/datamodels/$DATAMODEL_ID/monitoring"
popsink GET "/events?connector_id=$CONNECTOR_ID&level=critical&level=error&level=warn"
popsink GET "/connectors/$CONNECTOR_ID/logs"
popsink GET "/workers/resource/$RESOURCE_ID/status"
```

`/events` is the monitoring timeline of one connector, datamodel or
subscription — lifecycle actions, connector errors, dead-letter records, most
recent first. For a datamodel it includes its source connector's events, for a
subscription its target's: when a connector stops, that is why its children
are silent.

`/connectors/{id}/logs` takes `filter_ids`, a comma-separated list of
datamodel/subscription UUIDs, to narrow the log lines to one pipeline.

**Throughput and freshness**

```bash
SINCE=$(date -u -v-24H +%Y-%m-%dT%H:%M:%SZ)   # GNU: date -u -d '24 hours ago' ...
popsink GET "/workers/production-metrics?since=$SINCE&connector_id=$CONNECTOR_ID"
popsink GET "/workers/consumption-metrics?since=$SINCE&subscription_id=$SUB_ID"
popsink GET "/workers/production-metrics/daily?days=7&connector_id=$CONNECTOR_ID"
popsink GET "/workers/consumption-metrics/summary?subscription_id=$SUB_ID"   # lifetime + backlog
popsink GET "/datamodels/environment/monitoring-summary"
popsink GET "/datamodels/environment/monitoring-chart"
```

Production metrics are CDC counts bucketed by Debezium operation code: `c`
insert, `u` update, `d` delete, `r` **snapshot read**. `r` being 0 on an
established stream is normal — it only counts rows read during the initial
snapshot — so don't report it as a gap.

**Operate**

```bash
# every one of these needs POPSINK_ALLOW_WRITE=1, and a confirmed yes first
export POPSINK_ALLOW_WRITE=1                    # scope it to the confirmed call
popsink POST "/connectors/$CONNECTOR_ID/start"
popsink POST "/connectors/$CONNECTOR_ID/stop"
popsink POST "/connectors/$CONNECTOR_ID/restart"   # every pod of the connector
popsink POST "/datamodels/$DATAMODEL_ID/start"
popsink POST "/datamodels/$DATAMODEL_ID/stop"
popsink POST "/subscriptions/$SUB_ID/start"     # enable processing
popsink POST "/subscriptions/$SUB_ID/pause"     # disable processing
```

**Backfill**

A backfill reloads tables from the source into their targets. Every backfill
goes through `/backfills/`; preview it first — the preview resolves the same
selection as the trigger, without creating anything:

```bash
popsink GET  "/backfills/status?source_connector_id=$CONNECTOR_ID"   # current run and queue
popsink POST /backfills/preview "$SELECTION"     # what would be reloaded, what skipped
POPSINK_ALLOW_WRITE=1 popsink POST /backfills/ "$SELECTION"           # queue it, once confirmed
POPSINK_ALLOW_WRITE=1 popsink POST "/backfills/$RUN_ID/cancel"
```

The selection body is `BackfillSelectionRequest` (preview) and
`TriggerBackfillRequest` (trigger) in the live schema; read both before
building one. `POST /backfills/preview` and `POST /backfills/loadability` are
read-only but use `POST`, so the helper still asks for `POPSINK_ALLOW_WRITE=1`.

Incremental loads, for the sources that support them:

```bash
popsink GET  "/connectors/$CONNECTOR_ID/incremental-load-status"
popsink POST "/connectors/$CONNECTOR_ID/trigger-incremental-load"
popsink POST "/datamodels/$DATAMODEL_ID/trigger-incremental-load"
```

## 5. Guardrails

**Confirm before anything that changes state.** Read-only exploration is free;
the rest is not. Say plainly what will happen, to which named resource, and
wait for a yes. Treat these as requiring explicit confirmation:

- `DELETE` on anything — `/connectors/{id}`, `/datamodels/{id}`,
  `/subscriptions/{id}`, `/pipelines/{id}`, `/envs/{id}`. Deleting a
  subscription can drop objects in the customer's warehouse; check first with
  `GET /subscriptions/{id}/target-objects` (and `…/deletion-targets` on a
  connector, datamodel or subscription).
- `stop` / `pause` / `restart` / `rebalance` — halts or interrupts replication;
  lag starts accumulating immediately.
- `reset-source-offsets` — erases where a stopped source left off, so its next
  start resumes from the source's *current* position. Every change made in
  between is never captured; it needs a backfill to cover it.
- `POST /backfills/`, `replay`, `trigger-incremental-load`, `replay-source`,
  `rebuild-dynamic-table` — re-read source data and rewrite target data.
  Expensive on the source, on the warehouse, and on the bill.
- `time-precision-mode` and other one-way switches on an existing source — they
  change the shape of the data already delivered downstream.
- `PATCH` on connectors, datamodels or subscriptions — config changes can
  restart workers.

**Stay inside the ask.** One question ("is anything broken?") is a read pass,
not a licence to restart workers.

**Handle secrets like secrets.** Connector configs contain customer
credentials. The API redacts them to `"<redacted>"` on every read path, so do
not try to recover them, and never ask the user to paste one into the
conversation. When creating or updating a connector, have the user put the
credential in an environment variable or a file and pipe the body in with `-`,
rather than writing it into a command you show or log.

**Redact when reporting outward.** If output is going into a ticket, a
document, or anywhere public, strip client names, hostnames, schema and table
names, and IDs first.

## 6. Troubleshooting

| Symptom | Meaning |
|---|---|
| `401` on a call that worked minutes ago | Token expired (10 min). Exchange the key again. |
| `401 Invalid API key` | Key revoked, mistyped, or it grants no environment on *this* deployment. |
| `400 Environment <id> is not available on this deployment` | The key's environment belongs to another deployment, or hasn't synced here yet. |
| `400 This endpoint is only available in SELF_HOSTED mode` | API-key login is not enabled on that instance. Check `GET /config/deployment` → `deployment_mode`; get the user to confirm which instance they meant. |
| `503` on the key exchange | The control plane could not verify the key right now, or the key's environment has not synced to this instance yet. Transient: retry in a minute — it does **not** mean the key is revoked. |
| `502` on the key exchange | The control plane refused or garbled the verification. Not transient; report it to Popsink support. |
| `403` | The key's role (`user`) does not allow this action, or the endpoint is not meant for API keys at all. |
| `307` redirect | Missing or extra trailing slash. Use the path exactly as the schema spells it. |
| `422` | Body or query params don't match the schema — re-read it from `/api/openapi.json` rather than guessing. |
