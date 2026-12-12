---
name: gortex-controllers
description: "Work in the controllers area — 9 symbols across 1 files (95% cohesion)"
---

# controllers

9 symbols | 1 files | 95% cohesion

## When to Use

Use this skill when working on files in:
- `app/controllers/projects_controller.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/controllers/projects_controller.rb` | new, update, index, create, destroy, ... |

## Entry Points

- `app/controllers/projects_controller.rb::ProjectsController.create`

## Connected Communities

- **controllers +1 dirs · set_task** (2 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-2")
explore(operation:"context", task:"understand controllers", format:"gcx")
relations(operation:"usages", target:{symbol:"app/controllers/projects_controller.rb::ProjectsController.create"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
