---
name: gortex-helpers-taskshelper
description: "Work in the helpers · TasksHelper area — 12 symbols across 1 files (100% cohesion)"
---

# helpers · TasksHelper

12 symbols | 1 files | 100% cohesion

## When to Use

Use this skill when working on files in:
- `app/helpers/tasks_helper.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/helpers/tasks_helper.rb` | priority_badge, notes_preview, year_suffix, priority_label, overdue_class, ... |

## Entry Points

- `app/helpers/tasks_helper.rb::TasksHelper.linkify`
- `app/helpers/tasks_helper.rb::TasksHelper.recurrence_limit_text`
- `app/helpers/tasks_helper.rb::TasksHelper.due_tag`
- `app/helpers/tasks_helper.rb::TasksHelper.overdue_class`
- `app/helpers/tasks_helper.rb::TasksHelper.notes_preview`

## How to Explore

```
analyze(operation:"communities", id:"community-6")
explore(operation:"context", task:"understand helpers · TasksHelper", format:"gcx")
relations(operation:"usages", target:{symbol:"app/helpers/tasks_helper.rb::TasksHelper.linkify"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
