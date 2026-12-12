---
name: gortex-javascript-1-dirs
description: "Work in the javascript +1 dirs area — 16 symbols across 3 files (95% cohesion)"
---

# javascript +1 dirs

16 symbols | 3 files | 95% cohesion

## When to Use

Use this skill when working on files in:
- ``
- `app/javascript/app_path.js`
- `app/javascript/notifications.js`

## Key Files

| File | Symbols |
|------|---------|
| `` | getElementById, createTextNode, parse, appendChild, createElement, ... |
| `app/javascript/app_path.js` | appPath |
| `app/javascript/notifications.js` | start, notifyOs, setMuted, ensureContainer, onVisibilityChange, ... |

## Connected Communities

- **. +1 dirs** (2 cross-edges)

## How to Explore

```
analyze(operation:"communities", id:"community-15")
explore(operation:"context", task:"understand javascript +1 dirs", format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
