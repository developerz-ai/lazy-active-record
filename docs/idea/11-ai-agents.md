# 🤖 Coding agents make these mistakes

An agent reads files. It does not see the query log, the row counts or the production table sizes. A 2026 study of agents writing backends found data-layer defects to be the leading root cause of failures ([arXiv 2605.06445](https://arxiv.org/abs/2605.06445)). That study is about correctness; we found **no published measurement of N+1 rates in agent-written code**, so this page claims none.

## What they write, what happens

| Written | Problem | Autopilot |
|---|---|---|
| `row.items.count` in a serializer or view | one `COUNT` per row, even with `includes(:items)` | batched; a missing [counter](08-counts.md) is reported when it would pay |
| `row.items.count > 0` | counts all to learn if there is one | batched, and reported: use `.exists?` |
| `row.items.where(active: true)` in a model method | one query per row, invisible to the caller | fixed |
| `includes(:a, :b, c: [:d, :e])` "to be safe" | loads everything, reads two | fixed |
| `User.find(row.user_id)` | skips the association entirely | fixed |
| `if row.items.any?` then `row.items.each` | two queries per row | fixed |
| `Model.all.select { … }`, `.map(&:id)` | loads the table to filter or read one column | columns shrink; the rest is reported |
| `row.items.find_by(code: other.code)` | the argument changes every row | reported, with the rewrite |
| `rows.each { \|r\| r.update!(…) }` | one write per row | reported, with the bulk form |
| HTTP or LLM call inside the loop | not a query | out of scope |

Most of these stop mattering. That is the best help for an agent: **naive code is fast enough.**

## The report

For the rest, the tool talks to an agent as an instruction, not as a warning.

```text
UNBATCHABLE  app/models/order.rb:88  Order#discount_for
  ran 50 times in GET /orders; the argument differs per row
  SQL   SELECT … FROM discounts WHERE order_id = ? AND code = ? LIMIT 1
  WHY   `code` is computed from each row, so the queries share no template
  FIX   load the candidates once, pick in Ruby:
          discounts.detect { |d| d.code == code }
  CHECK bin/rails test test/models/order_test.rb
```

| Rule | |
|---|---|
| One finding, one line of code, one fix, one check | the agent can act without asking |
| Text for people, `--json` for tools, same content | no scraping |
| Ordered by rows and trips wasted, not by count | the first item is worth the most |
| Never print bind values | they are customer data |
| Say what was **not** seen | "no traffic on 14 controllers" beats a false all-clear |

## Surfaces

| Surface | Shape |
|---|---|
| `bin/rails lazy_active_record:report` | findings from this process or from a test run |
| Test output | one line per new unbatchable loop, at the test that found it |
| CI ratchet | a committed list of known unbatchable sites. New ones fail, fixed ones leave the list, and it only shrinks |
| Growth check | run a request with 2 rows and with 20. Query count must be equal. This finds an N+1 that a three-row test hides |
| Dead hint list | every `includes` never read, for a clean-up commit by an agent |
| `llms.txt` | one fetch tells an agent how to write code for an app that has this gem |

## What to tell an agent in an app that uses it

```markdown
- Active Record batches itself (lazy_active_record). Do not add includes/preload/eager_load for speed.
- Plain `.where`, `.count`, `.first` on an association inside a loop is fine.
- A lookup whose argument is computed per row is not. Run the report; follow FIX.
- One `update!` per row is still one write per row.
```

Apps in our [survey](../research/legacy-evidence.md#the-lesson-for-ai-written-code) already say the first line. Today it is mostly untrue.
