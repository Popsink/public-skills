# Runbooks

One file per failure mode. `SKILL.md` matches the evidence it collected
against the **Signature** of each, picks one, and follows it.

| Runbook | Symptom it starts from | Mode |
|---|---|---|
| [`connector-error`](connector-error.md) | A connector in `error`, its datamodels or subscriptions silent | diagnose-only |
| [`pending-changes`](pending-changes.md) | A connector running a configuration edited since it started | diagnose-only |
| [`all-tables-paused`](all-tables-paused.md) | A source running no pod because every one of its tables is paused | diagnose-only |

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
- **`action`** — one line per write the runbook may make. `ops act` refuses
  any other. `reversible` means undoing it is one more call and loses no data
  (a restart); `confirm` means it always waits for a yes, whatever the
  autonomy level.

| Section | Content |
|---|---|
| **Signature** | The alert, state, reason code, event code or log pattern that identifies it. |
| **Applies to** | Connector types and the instances it holds on, told by the live schema. |
| **Cause** | One paragraph. |
| **Repair** | The API calls through `ops act`, or the `helm` / `kubectl` command the human runs. |
| **Verify** | What to measure, over how long, and what counts as fixed. |
| **Escalate when** | The cases the client cannot fix, and what to collect. |

## Adding one

Same shape, placeholders only (`<connector-id>`, `<schema>.<table>`), no
client data. A runbook starts `diagnose-only`. Add its row above.
