---
name: gortex-models-recurrence
description: "Work in the models · Recurrence area — 26 symbols across 2 files (93% cohesion)"
---

# models · Recurrence

26 symbols | 2 files | 93% cohesion

## When to Use

Use this skill when working on files in:
- `app/models/month_day.rb`
- `app/models/recurrence.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/models/month_day.rb` | days_max, nth_of |
| `app/models/recurrence.rb` | build_anchored_dom, Recurrence, next_from, normalize_unit, day_of_month, ... |

## Entry Points

- `app/models/recurrence.rb::Recurrence.parse`
- `app/models/recurrence.rb::Recurrence.first_occurrence`
- `app/models/recurrence.rb::Recurrence.advance_month_anchored`

## Connected Communities

- **models · parse** (2 cross-edges)
- **models · MonthDay** (1 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-12")
explore(operation:"context", task:"understand models · Recurrence", format:"gcx")
relations(operation:"usages", target:{symbol:"app/models/recurrence.rb::Recurrence.parse"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
