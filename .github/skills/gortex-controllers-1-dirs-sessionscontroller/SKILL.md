---
name: gortex-controllers-1-dirs-sessionscontroller
description: "Work in the controllers +1 dirs · SessionsController area — 5 symbols across 2 files (100% cohesion)"
---

# controllers +1 dirs · SessionsController

5 symbols | 2 files | 100% cohesion

## When to Use

Use this skill when working on files in:
- `app/controllers/sessions_controller.rb`
- `app/models/user.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/controllers/sessions_controller.rb` | destroy, create, new, SessionsController |
| `app/models/user.rb` | User |

## Entry Points

- `app/controllers/sessions_controller.rb::SessionsController.create`

## How to Explore

```
analyze(operation:"communities", id:"community-14")
explore(operation:"context", task:"understand controllers +1 dirs · SessionsController", format:"gcx")
relations(operation:"usages", target:{symbol:"app/controllers/sessions_controller.rb::SessionsController.create"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
