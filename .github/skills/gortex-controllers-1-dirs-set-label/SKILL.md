---
name: gortex-controllers-1-dirs-set-label
description: "Work in the controllers +1 dirs · set_label area — 10 symbols across 2 files (100% cohesion)"
---

# controllers +1 dirs · set_label

10 symbols | 2 files | 100% cohesion

## When to Use

Use this skill when working on files in:
- `app/controllers/labels_controller.rb`
- `app/models/label.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/controllers/labels_controller.rb` | destroy, label_params, new, LabelsController, index, ... |
| `app/models/label.rb` | Label |

## Entry Points

- `app/controllers/labels_controller.rb::LabelsController.create`

## How to Explore

```
analyze(operation:"communities", id:"community-1")
explore(operation:"context", task:"understand controllers +1 dirs · set_label", format:"gcx")
relations(operation:"usages", target:{symbol:"app/controllers/labels_controller.rb::LabelsController.create"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
