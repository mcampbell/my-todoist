---
name: gortex-migrate-createcompletedoccurrences
description: "Work in the migrate · CreateCompletedOccurrences area — 3 symbols across 1 files (100% cohesion)"
---

# migrate · CreateCompletedOccurrences

3 symbols | 1 files | 100% cohesion

## When to Use

Use this skill when working on files in:
- `db/migrate/20260815180000_create_completed_occurrences.rb`

## Key Files

| File | Symbols |
|------|---------|
| `db/migrate/20260815180000_create_completed_occurrences.rb` | up, down, CreateCompletedOccurrences |

## Entry Points

- `db/migrate/20260815180000_create_completed_occurrences.rb::CreateCompletedOccurrences.up`

## How to Explore

```
analyze(operation:"communities", id:"community-22")
explore(operation:"context", task:"understand migrate · CreateCompletedOccurrences", format:"gcx")
relations(operation:"usages", target:{symbol:"db/migrate/20260815180000_create_completed_occurrences.rb::CreateCompletedOccurrences.up"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
