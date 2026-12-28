---
id: schema-registry-timeout
mode: diagnose-only
action: POST /connectors/{connector_id}/restart reversible
---

# A slow schema registry fails Avro serialization or decoding

## Signature

Check the instance's own registry first: `GET /healthchecks/schema-registry`.

Two shapes, one per kind of worker.

**Sources (Debezium-based).** The connector goes to `error`;
`GET /connectors/<connector-id>/logs` shows, in that order:
`SocketTimeoutException: Read timed out` on a `/subjects/…/versions` request,
then `Failed to serialize Avro data from topic`, then the engine terminating.
`reason_code` is usually `unreachable`.

**Lakehouse and file targets (Iceberg, Unity Catalog, Parquet).**
- Releases before 2026.11.26: the worker can stay `live` while the logs show
  `avro decode failed; skipping message` — **rows are being skipped for
  good**. A blip at boot can also leave it running degraded (tables created
  with every column as text, decimal rows refused).
- 2026.11.26 and later: the worker retries, then goes to `error` naming the
  registry failure (HTTP status or timeout), instead of skipping.

## Applies to

Sources on releases before 2026.09.25 for the source shape — later releases
wait longer and retry, but a long registry outage can still fail them. The
three target types above on releases before 2026.11.26.

## Cause

The registry answered too slowly, or not at all, and the worker treated one
slow answer as fatal (sources) or as a bad message to skip (targets, before
2026.11.26). On a self-hosted deployment, the registry is part of the
client's own install.

## Repair

`ops repair schema-registry-timeout` prints the branch for the instance's
release.

1. Restore the registry first: if `GET /healthchecks/schema-registry` is not
   `live`, the fix is there — its pods and its storage, on the deployment.
   Write the `kubectl` commands for the human; do not run them.
2. Once it answers, on the human's yes:

```bash
ops act schema-registry-timeout POST /connectors/<connector-id>/restart
```

A source resumes from its stored offsets (it re-snapshots only if its initial
snapshot had not finished).

### On <2026.11.26

3. A target that logged `avro decode failed; skipping message` has lost those
   rows for good: the restart does not bring them back. Tell the human before
   calling it fixed, and that covering the gap needs a replay or a backfill
   through `popsink-api` — outside this runbook.
4. In the report, the real fix: **upgrade to data-plane 2026.11.26 or later**,
   where a target stops in `error` instead of skipping rows.

### On >=2026.11.26

3. A target stopped in `error` without skipping anything: once the restart
   holds `live`, no row is missing. Nothing to replay, nothing to upgrade.

## Verify

```bash
ops wait <connector-id> 300 900
```

Holds `live` for 5 minutes, the logs no longer show the timeout or skip
lines, and the backlog of its subscriptions shrinks between two reads.

## Escalate when

- The registry is healthy and the failure comes back after the restart.
- Rows were skipped and the human wants help reconciling the gap.
