---
id: all-tables-paused
mode: diagnose-only
action: POST /datamodels/{datamodel_id}/start confirm
---

# A source running no pod because every table is paused

## Signature

- `GET /alerts` lists an `all_tables_paused` alert on a source connector;
  `paused_tables` counts its tables.
- The source still reads `live` on every pod, yet produces nothing: a source
  whose every table is paused runs no pod until one resumes. Its status alone
  cannot tell it from a healthy source.
- `GET /datamodels/?env=<env-id>&size=100` shows each of its datamodels paused.
- `GET /user-logs?env_id=<env-id>&action=datamodel_paused` names who paused
  each table, where the instance records it. Not every release does — neither
  there nor in `/events` — and then the author is unknown: ask.

## Applies to

Every source type, on instances whose live schema serves `GET /alerts`.

## Cause

Someone paused the tables one by one, or a script did. Nothing is broken: the
source does exactly what it was told. What makes it a problem is the gap —
**changes made to a table while it is paused are never captured**, and the gap
grows with every hour.

## Repair

Never resume on the agent's own reading: a pause is a person's decision.
Report who paused which tables and when, and ask which to resume and how to
cover the gap. Resuming a table takes one of two forms, both confirmed:

```bash
# resume only: the target misses every change made during the pause
ops act all-tables-paused POST /datamodels/<datamodel-id>/start
# resume and reload the table in full into each target that can be reloaded
echo '{"reload": true}' | ops act all-tables-paused POST /datamodels/<datamodel-id>/start -
```

Read the request body of `POST /datamodels/{datamodel_id}/start` in the live
schema before sending it. A reload re-reads the whole table from the source
and rewrites it in the target: say so, with the table's size if known. Its
answer's `backfill` lists the targets it left out — report them.

## Verify

```bash
ops wait <connector-id> 300 900
```

The status read `live` before the resume too, so it proves little here. Fixed
when the source holds `live` for the window, `GET /alerts` no longer lists the
alert, and
`GET /workers/production-metrics?since=<resume time>&connector_id=<connector-id>`
counts events on a resumed table that has changes — ask the human for one, or
wait for the source's usual traffic. With a reload,
`GET /backfills/status?source_connector_id=<connector-id>` shows its run
completed.

## Escalate when

- The human cannot say why the tables were paused and the author is unknown:
  leave them paused, report it.
- The reload's `backfill` leaves out a target the human needs: that target
  needs a backfill through `popsink-api`, outside this runbook.
