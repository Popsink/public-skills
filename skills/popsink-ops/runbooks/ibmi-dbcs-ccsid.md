---
id: ibmi-dbcs-ccsid
mode: diagnose-only
---

# IBM i source on a double-byte host: setup refused by the ODBC check

## Signature

Creating an IBM i source, checking its credentials or listing its tables
fails before any worker exists, on a host whose primary language uses a
double-byte CCSID (Chinese, Japanese, Korean). The error reads
`[SQLSTATE <state>, native code -<n>] <text>` with native code `-104`
(`Token … was not valid`), `-514` or `-501`. Regex:
`\[SQLSTATE \w+, native code -(104|514|501)\]`. The driver may add
`Message can not be translated successfully`; the answer may suggest setting
`client_ccsid`.

## Applies to

IBM i CDC sources (`IBMI_SOURCE`) on data-plane releases **before
2026.11.03**. The batch IBM i source still checks through ODBC on later
releases.

## Cause

The pre-flight check read the host through the IBM i Access ODBC driver for
Linux, which mis-converts statements to a double-byte job CCSID. The
pipeline itself reads through a different driver, so the check refused a
source that would have worked. From 2026.11.03 the CDC check uses the same
driver as the pipeline. Before that, the same fault could also leave primary
keys and columns empty without an error.

## Repair

No setting on the source or in the connector works around it, and this
runbook makes no write.

- CDC source: **upgrade to data-plane 2026.11.03 or later**, then run the
  credential check and the table listing again. `client_ccsid` plays no part
  for CDC from then on.
- Batch source on a double-byte host: escalate.

## Verify

The credential check passes, the table listing returns the libraries, and,
once the source is created and started, `ops wait <connector-id> 300 900`
holds; its datamodels carry their primary keys.

## Escalate when

- A batch IBM i source on a double-byte host.
- The error persists on 2026.11.03 or later.
- The host runs IBM i 7.2 (the check then fails differently, on missing
  journal columns).

Strip the host's language and CCSID details from anything sent outward
beyond "double-byte".
