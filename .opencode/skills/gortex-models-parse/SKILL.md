---
name: gortex-models-parse
description: "Work in the models · parse area — 9 symbols across 3 files (77% cohesion)"
---

# models · parse

9 symbols | 3 files | 77% cohesion

## When to Use

Use this skill when working on files in:
- `app/models/calendar_terms.rb`
- `app/models/point_in_time.rb`
- `app/models/recurrence.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/models/calendar_terms.rb` | CalendarTerms, month_number, token, ordinal |
| `app/models/point_in_time.rb` | PointInTime, resolve_date, parse, past? |
| `app/models/recurrence.rb` | build_anchored |

## Entry Points

- `app/models/point_in_time.rb::PointInTime.parse`

## Connected Communities

- **models · Recurrence** (2 cross-edges)
- **models · date_span** (1 cross-edges)
- **models · MonthDay** (1 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-11")
explore(operation:"context", task:"understand models · parse", format:"gcx")
relations(operation:"usages", target:{symbol:"app/models/point_in_time.rb::PointInTime.parse"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
