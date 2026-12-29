# 📖 Glossary

One word per thing. Use these in docs, code and reports.

| Word | Means |
|---|---|
| **Owner** | the record whose association or key is being read |
| **Cohort** | records likely to be treated alike, usually one query's result → [03](idea/03-cohorts.md) |
| **Peer** | another member of the same cohort |
| **Template** | a query minus the owner's key: "the same question" → [04](idea/04-batching.md) |
| **Call site** | the application frames a read came from |
| **Rent / buy** | run for one owner / batch for the rest → [05](idea/05-when-to-load.md) |
| **Shelf** | batched rows nobody has asked for yet, kept raw |
| **Claim** | an owner taking its rows from the shelf; only now do they become records |
| **Hint** | a hand-written eager load, no longer an order → [06](idea/06-eager-loading-as-hints.md) |
| **Flush point** | a moment when an unread hint must load |
| **Epoch** | a per-table write counter; an old one makes shelved rows stale → [09](idea/09-correctness.md) |
| **Profile** | what a call site did before |
| **Key domain** | the model a key column points at |
| **Overfetch** | rows or columns loaded and never read |
| **Ledger** | a table of +/− deltas whose sum is an exact count → [08](idea/08-counts.md) |
| **Unbatchable** | N different questions; reported, not fixed |
| **Plain Rails** | Active Record without this gem: the definition of right |
