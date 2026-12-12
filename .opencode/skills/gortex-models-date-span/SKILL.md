---
name: gortex-models-date-span
description: "Work in the models · date_span area — 24 symbols across 3 files (98% cohesion)"
---

# models · date_span

24 symbols | 3 files | 98% cohesion

## When to Use

Use this skill when working on files in:
- `app/models/calendar_terms.rb`
- `app/models/quick_add.rb`
- `app/models/task.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/models/calendar_terms.rb` | time |
| `app/models/quick_add.rb` | extract_recurrence_start!, QuickAdd, extract_due_offset!, extract_priority!, roll_ordinal_day, ... |
| `app/models/task.rb` | due_date |

## Entry Points

- `app/models/quick_add.rb::QuickAdd.date_span`
- `app/models/quick_add.rb::QuickAdd.extract_recurrence!`
- `app/models/quick_add.rb::QuickAdd.extract_recurrence_end!`
- `app/models/quick_add.rb::QuickAdd.extract_point_in_time!`
- `app/models/quick_add.rb::QuickAdd.roll_ordinal_day`

## How to Explore

```
analyze(operation:"communities", id:"community-10")
explore(operation:"context", task:"understand models · date_span", format:"gcx")
relations(operation:"usages", target:{symbol:"app/models/quick_add.rb::QuickAdd.date_span"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
