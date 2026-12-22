---
id: postgres-rds-replication
mode: diagnose-only
---

# PostgreSQL source on AWS RDS or Aurora: replication prerequisites refused

## Signature

The connector cannot be created or its credential check fails — there is no
worker yet, so no state or alert. The check answers one of:

| Message | Meaning |
|---|---|
| `Role "<user>" does not have the replication role.` | Releases before 2026.10.13: RDS/Aurora's `rds_replication` membership is not recognised. |
| `Role '<user>' cannot replicate: grant it the REPLICATION attribute …, or on AWS RDS/Aurora, GRANT rds_replication TO it.` | The account really lacks replication rights. |
| `CDC is not enabled for the given credentials.` | `wal_level` is not `logical`. |
| `Publication '<name>' is not found.` | The publication named in the connector does not exist. |
| `Replication slot '<name>' is not found.` | The slot named in the connector does not exist. |

Listing the tables may also mark one `REPLICA IDENTITY should be set to FULL`.

## Applies to

PostgreSQL sources on AWS RDS and Aurora, and other managed services that
grant replication through a role rather than an attribute.

## Cause

On RDS and Aurora, replication rights come from membership in
`rds_replication`; the `REPLICATION` attribute can never be set there. Until
data-plane 2026.10.13 the check only read the attribute, so it refused a
correctly configured account. The other messages are real missing
prerequisites.

## Repair

Everything happens on the client's database; this runbook makes no write.
Hand the DBA the steps that match the message:

1. Parameter group: `rds.logical_replication = 1`, then reboot the instance.
2. `GRANT rds_replication TO <user>;`
3. `CREATE PUBLICATION <name> FOR TABLE <schema>.<table>, …;` with the name
   entered in the connector.
4. `ALTER TABLE <schema>.<table> REPLICA IDENTITY FULL;` on captured tables.
5. On Aurora, point the connector at the writer (cluster) endpoint: readers
   cannot host replication slots.

If the first message appears with `rds_replication` already granted, the fix
is to **upgrade to data-plane 2026.10.13 or later** — no client-side setting
works around it.

## Verify

Run the connector's credential check again (create it, or its *Test* in the
UI) and see it pass; start it, then `ops wait <connector-id> 300 900`.

## Escalate when

- The check still refuses on 2026.10.13 or later with `rds_replication`
  granted and `wal_level = logical`.
- The check passes but the started connector goes to `error`: follow
  `connector-error`.
