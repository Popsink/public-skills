---
id: snowflake-empty-table
mode: diagnose-only
---

# Snowflake target: a subscribed table that never appears

## Signature

No error, no alert, no lag: the subscription and its target read `live`, yet
the table is missing in Snowflake — no `<prefix>_<SCHEMA>_<TABLE>_APPEND`
table and no dynamic table for it. The source table is empty, or has not
changed since it was subscribed.

## Applies to

Snowflake targets fed by CDC sources (IBM i, Oracle, SQL Server,
PostgreSQL), for subscriptions made on data-plane releases **before
2026.11.18**.

## Cause

On those releases the Snowflake objects were created on a table's first
change. CDC sources stream from "now" without a snapshot by default, so a
table that is empty or never changes sends nothing, and its destination never
gets created. From 2026.11.18, subscribing a table creates its destination
right away. Subscriptions made before the upgrade are not repaired by it.

## Repair

A backfill creates the missing destination before reading rows — an empty
table included. It is outside what this skill runs: hand it to the human
through `popsink-api`, preview first.

```bash
POPSINK_ALLOW_WRITE=1 popsink POST /backfills/preview '{"subscription_ids": ["<subscription-id>"]}'
POPSINK_ALLOW_WRITE=1 popsink POST /backfills/ '{"subscription_ids": ["<subscription-id>"]}'
```

Leave `truncate_history` unset: it deletes data in the client's warehouse.
The target must be `live`, or the dynamic table waits. Read
`TriggerBackfillRequest` in the live schema first. Then **upgrade to
data-plane 2026.11.18 or later** so new subscriptions do not need it.

## Verify

`GET /backfills/status?source_connector_id=<connector-id>` shows the item
done and its target object not failed; the client confirms the table exists
in Snowflake (the API cannot see it).

## Escalate when

- The item fails, stays pending, or its target object is marked failed.
- The response names the table as refused by the loader, or a table of the
  same name already exists in Snowflake without Popsink having created it.
