---
name: gortex-controllers-concerns-1-dirs
description: "Work in the controllers/concerns +1 dirs area — 10 symbols across 2 files (100% cohesion)"
---

# controllers/concerns +1 dirs

10 symbols | 2 files | 100% cohesion

## When to Use

Use this skill when working on files in:
- `app/controllers/concerns/authentication.rb`
- `app/models/session.rb`

## Key Files

| File | Symbols |
|------|---------|
| `app/controllers/concerns/authentication.rb` | terminate_session, authenticated?, after_authentication_url, Authentication, require_authentication, ... |
| `app/models/session.rb` | Session |

## Entry Points

- `app/controllers/concerns/authentication.rb::Authentication.start_new_session_for`
- `app/controllers/concerns/authentication.rb::Authentication.request_authentication`

## How to Explore

```
analyze(operation:"communities", id:"community-0")
explore(operation:"context", task:"understand controllers/concerns +1 dirs", format:"gcx")
relations(operation:"usages", target:{symbol:"app/controllers/concerns/authentication.rb::Authentication.start_new_session_for"}, format:"gcx")
```

_`format: "gcx"` returns the [GCX1 compact wire format](../../docs/wire-format.md) — round-trippable, ~27% fewer tokens than JSON. Drop it for JSON output; agents using `@gortex/wire` or the Go `github.com/gortexhq/gcx-go` package decode either._
