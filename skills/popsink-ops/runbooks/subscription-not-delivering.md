---
id: subscription-not-delivering
mode: diagnose-only
action: POST /connectors/{connector_id}/restart reversible
---

# A subscription created through the API never reaches its running target

## Signature

Silent: the subscription reads `live`, its target connector is `live` with no
error, no alert, no event — yet the target table is not fed.

- `ops backlog <subscription-id>` grows and never shrinks.
- `GET /workers/consumption-metrics?since=<creation time>&subscription_id=<subscription-id>`
  counts nothing.
- If a subscription of that target was deleted the same way,
  `GET /connectors/<target-connector-id>/logs` repeats
  `ConsumptionMetricsEmitter … status 404 … Subscription not found`.
- `GET /user-logs?env_id=<env-id>&action=subscription_created` shows the
  subscription was created after the target's last start or restart.

## Applies to

Target connectors on data-plane releases **before 2026.10.08**, when
subscriptions are created or deleted through the API, a script or Terraform
rather than the UI.

## Cause

A target worker reads its list of subscriptions when it starts. On those
releases, creating or deleting a subscription through the API did not restart
the running target, so it kept consuming the list it booted with. From
2026.10.08, those writes restart a running target themselves; a paused or
stopped target picks the change up at its next start.

## Repair

On the human's yes — a restart pauses delivery of every subscription of that
target for as long as its pods take to boot:

```bash
ops act subscription-not-delivering POST /connectors/<target-connector-id>/restart
```

Then **upgrade to data-plane 2026.10.08 or later**, or restart the target
after every API change to its subscriptions until then.

## Verify

```bash
ops wait <target-connector-id> 300 900
```

Then `ops backlog <subscription-id>` twice, minutes apart: it must shrink.
Consumption metrics count records for the subscription, and the `404`
lines stop.

## Escalate when

- On 2026.10.08 or later, a subscription created on a running target still
  consumes nothing after a restart.
- A large backlog built up and the human wants a controlled catch-up or help
  checking for a gap.
