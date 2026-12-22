---
id: connector-error
mode: diagnose-only
action: POST /connectors/{connector_id}/restart reversible
---

# A connector in error

## Signature

- `GET /alerts` lists a `connector_error` alert on the connector; its `reason`
  is the worker's error sentence.
- `GET /workers/resource/<connector-id>/status` reads `state: error`, with a
  `reason_code` and, per pod, `shards[]`.
- On a source, every datamodel it feeds is stopped with it (`datamodels` on
  the alert); on a target, every subscription it delivers is silent.

Read `reason_code` first; it picks the branch below.

| `reason_code` | Branch |
|---|---|
| `invalid_credentials`, `insufficient_permissions` | **Human fix first.** The external system refuses the account. |
| `unreachable` | **Retry once.** The system or the network was down. |
| `startup_failure`, `unknown` | **Read the events** before anything. |

Then read `GET /events?connector_id=<connector-id>&level=critical&level=error&level=warn`.
An event `worker.oom_killed` or `worker.crash_loop` is not this branch: the
pod is out of memory or crashing on its own, and a restart only resets the
loop. See *Escalate when*.

## Applies to

Every connector type that runs a worker. Instances whose live schema serves
`GET /alerts` and returns `reason_code` on the status; on an older one, read
the state and the events only.

## Cause

A worker reports `error` when it cannot carry on: the external system rejects
its account, cannot be reached, or the worker failed to start. Popsink keeps
the connector in `error` until it is restarted or seen `live` again — some
workers recover on their own once the system is back, most do not.

## Repair

**`invalid_credentials` / `insufficient_permissions`** — the account must be
fixed on the external system (password, grant, role), or the stored
credentials replaced in Popsink. Neither is the agent's to do: credentials are
never pasted into a conversation, and editing a connector is a `PATCH`
outside this runbook. Tell the human what the reason says is missing, then,
once they say it is fixed:

```bash
ops act connector-error POST /connectors/<connector-id>/restart
```

**`unreachable`** — check the instance's own dependencies first
(`GET /healthchecks/broker`, `/healthchecks/schema-registry`): if one is down,
it is not the connector's fault (escalate). Otherwise restart once, as above.
A second `unreachable` after the restart means the system is still down: do
not restart again, report it.

**`startup_failure` / `unknown`** — read `GET /connectors/<connector-id>/logs`
around the event's `ts`. A message naming a missing grant or a bad value is
the first branch. Otherwise restart once.

`restart` answers `409` while a pod is still starting: wait a minute and read
the status again, do not retry in a loop.

A restart recreates the pods on the image the instance now declares. If
`GET /alerts` holds an `outdated_image` alert on the connector, the restart
also moves it from `running_image` to `declared_image`: say so in the plan —
a deployment that cannot pull that image turns a restart into an outage.

## Verify

```bash
ops wait <connector-id> 300 900
```

Fixed when the connector holds `live` on every pod for 5 minutes, **and** data
moves again:

- a source: `GET /workers/production-metrics?since=<restart time>&connector_id=<connector-id>`
  counts events after the restart — on a table that has changes;
- a target: `ops backlog <subscription-id>` for one of its subscriptions
  shrinks between two reads a few minutes apart.

The alert closes on the next sweep once the connector is seen `live`. A
connector back in `error` within the window is a failed repair.

## Escalate when

- `worker.oom_killed` events: follow `worker-oom`.
- `worker.crash_loop` events with no memory kill: the pod fails on its own —
  an image that cannot start, a configuration the worker refuses. Collect the
  event messages and the logs; the fix is the human's.
- A healthcheck of the instance is down.
- The same error comes back after one restart and the human confirms the
  external system is reachable and the account is valid.
