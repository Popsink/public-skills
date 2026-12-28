---
name: popsink-ops
description: Keep a self-hosted Popsink data plane's pipelines running — start from a symptom (a connector in error, a pipeline that stopped delivering, an alert on the Dashboard), diagnose it against a catalogue of known failures, propose one repair, apply it within the autonomy the client set, and verify it took before calling it fixed. Use when the user asks to fix, repair, heal or keep healthy a Popsink pipeline, connector or subscription, or asks why one stopped. Builds on popsink-api, which must be installed beside it.
---

# Popsink ops

Repair a Popsink pipeline the way an on-call engineer would: **diagnose →
plan → confirm → act → verify → report**, in that order, every time. A repair
that was not verified did not happen.

This skill drives the API through `popsink-api` — same helper, same
`POPSINK_URL` and `POPSINK_API_KEY`, same guardrails. Read its `SKILL.md`
first if it is not loaded.

## Setup

**The key.** Repairs need a key that can restart and resume, nothing more.
Where the instance offers an `operator` role, create the key with it on the
environments to watch: it may start, stop, restart and resume, never edit or
delete. Otherwise a `user` key — and the guardrails below are all that bound
it.

**The autonomy level**, set by the client, read from
`~/.config/popsink/ops.conf` (or `$POPSINK_OPS_CONFIG`):

```ini
autonomy=propose
```

| Level | What the agent may do |
|---|---|
| `observe` | Diagnose and report. Never writes, even on a yes; repairs go into the report for the human to run. |
| `propose` | The default. Every write waits for the human's explicit yes. |
| `repair-reversible` | A `reversible` action of a runbook in `repair` mode goes ahead alone; everything else waits for a yes. |

`scripts/ops` enforces this: every write in this skill goes through
`ops act`, which refuses a call its runbook does not list and asks for a yes
when the level requires one.

```bash
alias popsink="$PWD/skills/popsink-api/scripts/popsink"
alias ops="$PWD/skills/popsink-ops/scripts/ops"
ops autonomy        # prints the level in force
```

## The loop

Pick a run id once, `export POPSINK_OPS_RUN=$(date -u +%Y%m%dT%H%M%SZ)`:
every write of this run carries it in the instance's audit trail.

### 0. Read the release

```bash
ops version          # the instance's data-plane release, or unknown and why
```

A repair right on the latest release can be wrong, or harmful, on an older
one: runbooks name the release that changes them. Unknown (an instance older
than `GET /config/version`): ask the human for the APP VERSION of
`helm list -n <namespace>` and `export POPSINK_OPS_RELEASE=<it>`. Without it,
stay in diagnosis — `ops act` never goes alone on an unknown release, and
refuses any runbook bounded by `applies_to`.

### 1. Diagnose

Start from the symptom the user gave, then widen until the evidence points at
one resource:

```bash
popsink GET "/alerts?env=$ENV"                                  # open alerts, newest first
popsink GET "/workers/resource/$RESOURCE_ID/status"             # state, reason_code, every pod
popsink GET "/events?connector_id=$CONNECTOR_ID&level=critical&level=error&level=warn"
popsink GET "/connectors/$CONNECTOR_ID/logs"
popsink GET "/user-logs?env_id=$ENV&from_date=$SINCE"           # who changed what, recently
```

A datamodel or a subscription in trouble is usually its connector's trouble:
read the connector's status before the child's. Note the time you start; the
verification measures from the repair.

Match what you collected against the **Signature** of each runbook in
[`runbooks/`](runbooks/README.md). Exactly one should hold. None, or two that
contradict each other: do not improvise a repair — go to *Report* and say no
runbook matched.

### 2. Plan

Read the repair for this release: `ops repair <runbook>`. Then write the plan
before touching anything, in four lines:

- **Runbook** — which one matched, and the evidence that made it match.
- **Repair** — the exact call(s), on which named resource.
- **Expected effect** — what changes, and what is interrupted meanwhile.
- **Verification** — what you will measure, over how long, and what counts
  as fixed.

Where the live schema offers `dry_run` on the call
(`jq '.paths["<path>"].post.parameters'` on `/api/openapi.json`), run the
dry-run and put its answer in the plan.

### 3. Confirm

Show the plan and wait for a yes — unless `ops autonomy` is
`repair-reversible` and the runbook's front matter says `mode: repair` with
the action `reversible`. A yes covers the calls of this plan, on these
resources, once; not the next plan.

### 4. Act

```bash
POPSINK_OPS_CONFIRMED=1 ops act <runbook> POST /connectors/<connector-id>/restart
```

`POPSINK_OPS_CONFIRMED=1` goes on the single command the human just approved,
never exported. Two kinds of repair are never run by the agent, only written
out for the human: an edit of a connector (its credentials, its
`advanced.resources` memory limit) and anything at the deployment level — a
`helm upgrade`, a `kubectl` command, an upgrade of the release.

### 5. Verify

Re-measure the symptom the runbook's **Verify** names, over its window:

```bash
ops wait <resource-id> 300 900          # live on every pod, held 5 min, within 15
ops backlog <subscription-id>           # twice, minutes apart: it must shrink
```

The repair is **done** only when the measurement says so. Back in `error`,
`live` but not moving, an alert still open past the window: the repair
**failed**. Say so; do not stack a second, different repair on top without a
new plan and a new yes.

### 6. Report

Four lines, whatever the outcome:

- **Symptom** — what was wrong, on which resource, since when.
- **Cause** — the runbook that matched, and the evidence.
- **Action** — the call made, or the command handed to the human.
- **Proof** — the measurement, its window, and *verified* or *failed*.

When the runbook's branch for this release says the real fix is an upgrade,
a fifth line: **Upgrade** — to which data-plane release, and what it fixes.

**Stop and escalate** when the loop has failed twice on the same symptom, or
no runbook matched. Hand the human what support needs: the symptom, the
runbook tried, the measurements, the release `ops version` read, and the event codes with their timestamps.

## Guardrails

Everything in `popsink-api`'s guardrails holds. On top of it:

- **One runbook, one plan, one yes.** Calls outside the runbook go through
  `popsink-api` with its own confirmation — and are no longer this loop.
- **Never edit, delete, replay or reset** from this skill: no `PATCH`, no
  `DELETE`, no `sync`, `replay`, `reset-source-offsets` or backfill. If the
  repair needs one, it is the human's call; write it out.
- **Never restart in a loop.** One restart per plan. A `409` means a pod is
  still starting: wait, read again.
- **Report outward without client data.** Anything meant for Popsink support,
  a ticket or a chat outside the client — connector configs, hostnames,
  schema, table and column names, ids, raw log lines — is stripped first.
  The report to the user may name their own resources; the one to Popsink
  may not.
