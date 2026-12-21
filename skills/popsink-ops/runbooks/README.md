# Runbooks

One file per failure mode. `SKILL.md` matches the evidence it collected
against the **Signature** of each, picks one, and follows it.

| Runbook | Symptom it starts from | Mode |
|---|---|---|
| [`connector-error`](connector-error.md) | A connector in `error`, its datamodels or subscriptions silent | diagnose-only |
| [`pending-changes`](pending-changes.md) | A connector running a configuration edited since it started | diagnose-only |
| [`all-tables-paused`](all-tables-paused.md) | A source running no pod because every one of its tables is paused | diagnose-only |
| [`worker-oom`](worker-oom.md) | `worker.oom_killed` events: a worker killed for memory, restarting | diagnose-only |
| [`kafka-sasl-empty-password`](kafka-sasl-empty-password.md) | A SASL Kafka connector that will not start, no password stored | diagnose-only |
| [`schema-registry-timeout`](schema-registry-timeout.md) | Avro serialization or decoding failing on a slow schema registry | diagnose-only |
| [`subscription-not-delivering`](subscription-not-delivering.md) | A `live` subscription whose target consumes nothing | diagnose-only |
| [`snowflake-empty-table`](snowflake-empty-table.md) | A subscribed table missing in Snowflake, no error | diagnose-only |
| [`snowflake-reserved-word`](snowflake-reserved-word.md) | Snowflake `SQL compilation error … unexpected '<WORD>'` | diagnose-only |
| [`oracle-long-transaction`](oracle-long-transaction.md) | Oracle lag growing and database CPU high, no error | diagnose-only |
| [`postgres-rds-replication`](postgres-rds-replication.md) | A PostgreSQL source on RDS/Aurora refused at its credential check | diagnose-only |
| [`ibmi-signon-rejected`](ibmi-signon-rejected.md) | `IBM i rejected the sign-on` | diagnose-only |
| [`ibmi-dbcs-ccsid`](ibmi-dbcs-ccsid.md) | An IBM i source on a double-byte host refused with `native code -104` | diagnose-only |

**Releases.** Several runbooks hold only before a given data-plane release,
which fixed the cause; past it, they say so and the repair is the upgrade.
The API does not expose the release: read it with `helm list -n <namespace>`
(APP VERSION), or ask the human.

## Shape

Every runbook opens with a front matter that `scripts/ops` reads, then the
same six sections.

```markdown
---
id: <file name without .md>
mode: diagnose-only | repair
action: <METHOD> <path with {placeholders}> reversible | confirm
---
```

- **`mode`** — `repair` once an automated evaluation has proven the repair on a
  real pipeline; `diagnose-only` until then. A `diagnose-only` runbook may
  still act, on the human's yes: it never acts on autonomy alone.
- **`action`** — one line per write the runbook may make; none when the
  repair is the human's alone. `ops act` refuses any other. `reversible` means undoing it is one more call and loses no data
  (a restart); `confirm` means it always waits for a yes, whatever the
  autonomy level.

| Section | Content |
|---|---|
| **Signature** | The alert, state, reason code, event code or log pattern that identifies it. |
| **Applies to** | Connector types and the instances it holds on, told by the live schema. |
| **Cause** | One paragraph. |
| **Repair** | The API calls through `ops act`, or what the human does: a connector edit, a step on the source system, an upgrade. |
| **Verify** | What to measure, over how long, and what counts as fixed. |
| **Escalate when** | The cases the client cannot fix, and what to collect. |

## Adding one

Same shape, placeholders only (`<connector-id>`, `<schema>.<table>`), no
client data. A runbook starts `diagnose-only`. Add its row above.
