---
id: kafka-sasl-empty-password
mode: diagnose-only
action: POST /connectors/{connector_id}/restart reversible
---

# Kafka connector stored with an empty SASL password

## Signature

A Kafka source or target with `security_protocol` `SASL_PLAINTEXT` or
`SASL_SSL` that will not start.

- Releases before 2026.12.10: the worker crash-loops — `worker.crash_loop`
  events, a `connector_error` alert, `reason_code` `startup_failure` or
  `unknown` — and `GET /connectors/<connector-id>/logs` shows
  `sasl\.username and sasl\.password must be set`. The edit form still shows
  the SASL fields as filled in.
- 2026.12.10 and later: the worker parks in `error` without looping,
  `reason_code` `invalid_credentials`, with the reason
  `sasl_password is empty in the worker's configuration (…)` or
  `… the '<redacted>' placeholder, not a credential`.

## Applies to

`KAFKA_SOURCE` and Kafka targets using SASL with `PLAIN`, `SCRAM-SHA-256` or
`SCRAM-SHA-512`.

## Cause

An update that sent the password empty — an API `PATCH`, a script cloning a
connector — overwrote the stored secret on releases before 2026.12.10, and
the broker client refuses to start without one. From 2026.12.10 such a write
is refused (`422`), and a blank password on update keeps the stored one for
the same username. Connectors emptied before the upgrade stay empty: the
upgrade does not restore the password.

## Repair

The password must be re-entered by the human — never pasted into the
conversation, and the agent does not `PATCH`. Ask them to edit the connector
and set `sasl_password` (or the secret its `valueFrom` names). Once they say
it is done:

```bash
ops act kafka-sasl-empty-password POST /connectors/<connector-id>/restart
```

## Verify

```bash
ops wait <connector-id> 300 900
```

Fixed when it holds `live` on every pod for 5 minutes, no new
`worker.crash_loop` event appears, the `connector_error` alert closes, and the
logs no longer show the SASL line.

## Escalate when

- The password is set and the same reason comes back on 2026.12.10 or later:
  the secret may not reach the pod (`valueFrom`).
- The broker refuses the credential itself: that reads `invalid_credentials`
  with the broker's own message, or `unreachable` — follow `connector-error`.
- The mechanism is `OAUTHBEARER` or `GSSAPI`: not supported by the Kafka
  workers.
