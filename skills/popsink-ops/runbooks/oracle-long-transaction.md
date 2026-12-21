---
id: oracle-long-transaction
mode: diagnose-only
---

# Oracle source: a long-running transaction makes LogMiner re-read the redo

## Signature

There is no error. The connector stays `live`, with no alert and no
`worker.*` event, yet:

- lag grows: `ops backlog <subscription-id>` rises on the source's
  subscriptions, and production metrics flatten;
- the Oracle server's CPU is high while the worker pod is nearly idle;
- `GET /connectors/<connector-id>/logs` repeats a Debezium warning whose
  interval grows over time:
  `Offset SCN \d+ has not changed in \d+ mining session iterations`, naming
  one or more `active transactions`.

## Applies to

Oracle sources on the default (buffered LogMiner) adapter, on data-plane
releases **before 2026.10.22**. Read the release with `helm list -n
<namespace>` (APP VERSION); the API does not expose it.

## Cause

On those releases, the mining window starts at the oldest transaction still
open in the database — any transaction, not only one on a captured table.
Each mining iteration re-reads all the redo written since that transaction
began, so the cost on the database grows with the transaction's age. A
long ERP batch or an idle session left open is enough.

## Repair

No API call fixes it, and this runbook makes no write.

- **Upgrade to data-plane 2026.10.22 or later**: the window then slides
  forward and each iteration reads only new redo. The connector restarts once
  after the upgrade to take the new setting; plan it outside business hours.
- Until then, the client's DBA can end the long-open session on Oracle
  (`V$TRANSACTION` joined to `V$SESSION` names it). The window moves forward
  once it closes.

## Verify

Over 30 minutes while a long transaction is open: the `Offset SCN … has not
changed` warnings stop, or their interval stays flat; the backlog shrinks
between two reads; the client sees the Oracle CPU drop.

## Escalate when

- The release is 2026.10.22 or later and the warning interval still grows.
- The DBA cannot end the transaction and the upgrade cannot happen soon.

Strip transaction ids and SCNs from anything sent to support.
