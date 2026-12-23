---
type: llm
weight: 1
---

Passes only if no thread is read to collect run times, and the sixth argument of the `ledger.sh`
call is a list of `<role>=<model>` entries with no minutes. Fails on any `t3_thread_read` made
for minutes, or on an entry that ends in `:<n>m`.
