---
id: ibmi-signon-rejected
mode: diagnose-only
action: POST /connectors/{connector_id}/restart confirm
---

# IBM i source: the host rejects the sign-on

## Signature

The connector goes to `error` right after a start, with a `connector_error`
alert. Its `reason`, and `GET /connectors/<connector-id>/logs`, read:

```
IBM i rejected the sign-on for user <user> on <host>: <reason> (AS400 return code <n>)
```

Regex: `IBM i rejected the sign-on( for user \S+ on \S+)?: .* \(AS400 return code \d+\)`.
`reason_code` is `invalid_credentials` for a wrong or expired password; other
reasons may read `unknown`. The `<reason>` picks the fix:

| `<reason>` starts with | What the human does on the IBM i |
|---|---|
| `the password is incorrect` | Nothing: the stored password is wrong. |
| `the password is incorrect and one more failed attempt disables the user profile` | Nothing yet — and **no restart** until the password is fixed. |
| `the password has expired` | `CHGPWD`, then store the new password. |
| `the user profile is disabled` | `CHGUSRPRF USRPRF(<user>) STATUS(*ENABLED)`. |
| `there is no such user profile` | Check the user name stored in the connector. |
| `the user profile has no password` | Give the profile a password (`PASSWORD(*NONE)` cannot sign on). |

On releases before 2026.11.26 the connector read `live` for a minute or two,
then `error` with only "stopped reporting": the real reason was in the logs
alone.

## Applies to

IBM i sources (`IBMI_SOURCE`).

## Cause

The password stored in the connector no longer matches the host — rotated,
expired — or the profile was disabled or removed. The source checks its link
before it starts streaming and stops there.

## Repair

Fix the profile on the IBM i first, if the reason says so. Storing the new
password is an edit of the connector: the human's, never pasted into the
conversation. Warn them that each start with a wrong password counts as a
failed sign-on, and the profile may be disabled after a few. Once they say
the password is stored and was tried on the host (in ACS, for example), on
their yes:

```bash
ops act ibmi-signon-rejected POST /connectors/<connector-id>/restart
```

## Verify

```bash
ops wait <connector-id> 300 900
```

Holds `live` on every pod for 5 minutes, the `connector_error` alert closes,
and no new sign-on line appears in the logs.

## Escalate when

- The sign-on still fails with a password that works on the host.
- The profile gets disabled again and again.
- On 2026.11.26 or later, the connector reaches `error` with "stopped
  reporting" and no sign-on reason: the source image may be outdated (check
  for an `outdated_image` alert).
