---
name: gortex-controllers-4-dirs
description: "Work in the controllers +4 dirs area — 21 symbols across 7 files (82% cohesion)"
---

# controllers +4 dirs

21 symbols | 7 files | 82% cohesion

## When to Use

Use this skill when working on files in:
- `app/controllers/completed_occurrences_controller.rb`
- `app/controllers/tasks_controller.rb`
- `app/models/completed_occurrence.rb`
- `app/models/task.rb`
- `spec/helpers/tasks_helper_spec.rb`
- `spec/models/task_spec.rb`
- `spec/requests/tasks_spec.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/controllers/completed_occurrences_controller.rb` | CompletedOccurrencesController, show |
| `app/controllers/tasks_controller.rb` | search |
| `app/models/completed_occurrence.rb` | CompletedOccurrence |
| `app/models/task.rb` | compose_due_at, complete!, ends_on_date, ends_on_time, ends_on_or_after_next_occurrence, ... |
| `spec/helpers/tasks_helper_spec.rb` | class_for |
| `spec/models/task_spec.rb` | dated |
| `spec/requests/tasks_spec.rb` | complete_tasks |

## Entry Points

- `app/models/task.rb::Task.compose_due_at`
- `app/controllers/tasks_controller.rb::TasksController.search`
- `app/models/task.rb::Task.complete!`
- `app/models/task.rb::Task.compose_recurrence_ends_at`
- `app/models/task.rb::Task.skip!`

## Connected Communities

- **controllers +1 dirs · set_task** (3 cross-edges)
- **models · Recurrence** (1 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-13")
explore(operation:"context", task:"understand controllers +4 dirs", format:"gcx")
relations(operation:"usages", target:{symbol:"app/models/task.rb::Task.compose_due_at"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
