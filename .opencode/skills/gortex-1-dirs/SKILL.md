---
name: gortex-1-dirs
description: "Work in the . +1 dirs area — 7 symbols across 2 files (85% cohesion)"
---

# . +1 dirs

7 symbols | 2 files | 85% cohesion

## When to Use

Use this skill when working on files in:
- ``
- `app/javascript/notifications.js`

## Key Files

| File | Symbols |
|------|---------|
| `` | querySelectorAll, setAttribute, catch |
| `app/javascript/notifications.js` | syncMuteButtons, requestNotificationPermission, onClick, muted |

## Entry Points

- `app/javascript/notifications.js::onClick`

## Connected Communities

- **javascript +1 dirs** (1 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-7")
explore(operation:"context", task:"understand . +1 dirs", format:"gcx")
relations(operation:"usages", target:{symbol:"app/javascript/notifications.js::onClick"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
