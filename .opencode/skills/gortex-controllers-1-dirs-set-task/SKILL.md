---
name: gortex-controllers-1-dirs-set-task
description: "Work in the controllers +1 dirs · set_task area — 37 symbols across 2 files (95% cohesion)"
---

# controllers +1 dirs · set_task

37 symbols | 2 files | 95% cohesion

## When to Use

Use this skill when working on files in:
- `app/controllers/tasks_controller.rb`
- `app/models/project.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/controllers/tasks_controller.rb` | recurrence_is_sub_day?, overdue, today, apply_recurrence_anchors!, preserve_quick_add_input!, ... |
| `app/models/project.rb` | Project |

## Entry Points

- `app/controllers/tasks_controller.rb::TasksController.create`
- `app/controllers/tasks_controller.rb::TasksController.due_since`
- `app/controllers/tasks_controller.rb::TasksController.upcoming`
- `app/controllers/tasks_controller.rb::TasksController.completed`
- `app/controllers/tasks_controller.rb::TasksController.complete`

## Connected Communities

- **controllers +4 dirs** (5 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-3")
explore(operation:"context", task:"understand controllers +1 dirs · set_task", format:"gcx")
relations(operation:"usages", target:{symbol:"app/controllers/tasks_controller.rb::TasksController.create"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
