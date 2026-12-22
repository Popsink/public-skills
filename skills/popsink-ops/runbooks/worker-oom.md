---
id: worker-oom
mode: diagnose-only
action: POST /connectors/{connector_id}/restart confirm
---

# A worker killed for running out of memory

## Signature

- `GET /events?connector_id=<connector-id>&level=critical` holds
  `worker.oom_killed` rows: `Shard <n>: ran out of memory (OOMKilled) and
  keeps restarting.` (or `… and was restarted.` for a first kill). Regex:
  `ran out of memory( \(OOMKilled\))? and (keeps restarting|was restarted)`.
- The connector is in `error` or flaps through `building`, with a
  `connector_error` alert. Rely on the event code: the `reason_code` reads
  `startup_failure` or `unknown` depending on the wording.
- Releases before 2026.12.07 record no such event: the OOM shows only in the
  status `reason`. Before 2026.12.10 the connector can even read `live`
  between two kills.

A backfill item that fails with `killed by the container memory limit`
(event `backfill.failed`) is not this runbook: escalate it.

## Applies to

Every connector that runs a worker. Heavy cases seen: a Snowflake target
delivering hundreds of tables, Unity Catalog targets, CDC sources on large
tables.

## Cause

The worker's container goes over its memory limit and Kubernetes kills it;
it restarts and is killed again. The limit is set **per connector**, by its
`advanced.resources` — not by the deployment's Helm values, which size the
data plane itself, never the workers.

| Tier | Requests → limits |
|---|---|
| `small` | 100m / 256Mi → 500m / 512Mi |
| `middle` | 500m / 256Mi → 1 / 2Gi |
| `big` | 1 / 1Gi → 2 / 4Gi |
| `xl` | 2 / 2Gi → 4 / 8Gi |

## Repair

Raising the limit is an edit of the connector: the human's, never the
agent's. Propose one step up — the next tier, or an explicit limit:

```json
{"advanced": {"resources": "big"}}
{"advanced": {"resources": {"limits": {"memory": "8Gi"}}}}
```

`PATCH /connectors/{connector_id}` **replaces `json_configuration` whole**:
the human reads it first, changes `advanced.resources` only, and sends the
whole object back. Memory is bounded from 32Mi to 64Gi; a request the
cluster's nodes cannot hold leaves the pod `Pending` with no error, so check
the nodes' size before going past `xl`. For a Snowflake target with several
hundred tables, `xl` is the usual size.

The edit opens a `pending_changes` alert: it applies at the next start. Once
the human has saved it, on their yes:

```bash
ops act worker-oom POST /connectors/<connector-id>/restart
```

## Verify

```bash
ops wait <connector-id> 600 1200
```

Fixed when it holds `live` on every pod for 10 minutes, no new
`worker.oom_killed` row appears in `/events` after the restart, and the
`pending_changes` and `connector_error` alerts are closed.

## Escalate when

- Still killed at `xl` or at an explicit limit the nodes can hold: some
  memory growth is a product defect, not a sizing problem.
- Only one table or one connector type triggers it.
- The pod stays `Pending` after the edit.
- A backfill loader is the one killed.
