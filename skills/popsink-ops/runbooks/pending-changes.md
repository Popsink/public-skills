---
id: pending-changes
mode: diagnose-only
action: POST /connectors/{connector_id}/restart reversible
---

# A connector running a configuration edited since it started

## Signature

- `GET /alerts` lists a `pending_changes` alert on the connector.
- The connector is `live`: it works, on the configuration it booted with.
- `GET /user-logs?env_id=<env-id>&action=connector_updated` names who edited
  it and when — after the connector's last start or restart.

## Applies to

Every connector type that runs a worker, on instances whose live schema serves
`GET /alerts`.

## Cause

A connector's pods read their configuration when they start. An edit stored
afterwards — a setting, a shard count, a table added — waits for the next
start. Until then the connector runs as it was, which surprises whoever made
the edit and expects it in effect.

## Repair

Ask whether the edit should apply now — its author may be waiting for a quiet
moment, since a restart interrupts replication for as long as the pods take to
boot. Name the edit's author and time from the user logs. On a yes:

```bash
ops act pending-changes POST /connectors/<connector-id>/restart
```

`restart` answers `409` while a pod is still starting: wait a minute, read the
status again.

An `outdated_image` alert on the same connector means the restart also moves
it to `declared_image`: two changes in one restart. Say so in the plan.

## Verify

```bash
ops wait <connector-id> 300 900
```

Fixed when the connector holds `live` on every pod for 5 minutes **and**
`GET /alerts` no longer lists the `pending_changes` alert — the sweep closes it
only once the connector is seen `live` on its stored configuration, so the
alert staying open past the window means the new configuration did not take.

## Escalate when

- The restart lands the connector in `error`: the edit itself is wrong. Do not
  revert it — the agent does not `PATCH`. Follow `connector-error` for the
  reason, and tell the human which edit came before it.
- The alert stays open while the connector holds `live` for the whole window.
