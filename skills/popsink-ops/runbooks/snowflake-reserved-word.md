---
id: snowflake-reserved-word
mode: diagnose-only
---

# Snowflake target: a column named with a reserved word

## Signature

`GET /connectors/<target-connector-id>/logs` repeats, every few seconds:

```
Failed to provision Snowflake table/pipe for <table>: SQL compilation error:
syntax error line 1 at position <n> unexpected '<WORD>'.
```

Regex: `Failed to provision Snowflake table/pipe for .*SQL compilation error:\s*syntax error line \d+ at position \d+ unexpected '(\w+)'`.
`<WORD>` is a Snowflake reserved word used as a column name — `ORDER`,
`GROUP`, `VALUES`, `CHECK`, `START`, `SET`… Every statistics line reads
`appended=0`; the table gets no rows. On releases before 2026.10.23 other
tables of the same target can be held up too; from then the target shows
`error` naming the table, with a `connector_error` alert, while the rows wait.

## Applies to

Snowflake targets on data-plane releases **before 2026.09.25**, whatever the
source. Other targets quote every identifier and are not affected.

## Cause

The Snowflake target wrote simple column names unquoted in its `CREATE
TABLE`, and a reserved word does not compile unquoted. Creating the table by
hand does not help: the statement fails to compile before Snowflake checks
whether the table exists. From 2026.09.25 such a column is quoted
(`"ORDER"`), matching what existing tables already hold.

## Repair

Nothing the API can change fixes it on an affected release, and this runbook
makes no write. Do not suggest renaming the source column — it is the
client's schema.

- **Upgrade to data-plane 2026.09.25 or later**, then restart the target so
  it runs the new image (an `outdated_image` alert names it).
- Until then, the only way to free the other tables is for the human to drop
  that table from the target's subscriptions.

## Verify

After the restart, `ops wait <target-connector-id> 300 900`; the
provisioning line no longer appears in the logs, the alert is closed, and the
client sees rows in the table.

## Escalate when

- The error persists on 2026.09.25 or later — a word missing from the list,
  or two columns that differ only by case.
- The error reads `invalid identifier` rather than `unexpected '<WORD>'`: a
  different cause.
