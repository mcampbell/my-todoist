@AGENTS.md

# CLAUDE.md

Goal: work in this Rails app the way its existing patterns already work.

Success means:

- `bin/rspec` and `bin/rubocop` pass on every change
- New grammars follow the `extract_*!` pattern in `quick_add.rb`
- Scope stays single-user: one server, internet-facing behind nginx + login

Stop when: tests are green, lint is clean, and the change fits the patterns
below.

## App

Single-user Todoist clone. Rails 8.1, Ruby 3.4, SQLite, ERB, RSpec.
Wholly LLM-coded — follow this file and `specs/` as the style reference.
Single user, served on the internet behind nginx (TLS) and a login wall:
authentication and security work is in scope; multi-user and authorization
stay out of scope. Deploy steps: `design/deploy-nginx.md`. Load only
Active Record, Action Controller, Action View, and Active Model; add another Rails framework
(Active Job, Solid Queue, Active Storage, Action Mailer, Action Cable) only
when a specific feature needs it. Keep due reminders client-side (a JS
poll shows in-page toasts) unless a feature requires a background job.
Serve assets via Propshaft + Importmap; this project has no Node tooling.

## Commands

| Command | Purpose |
|---|---|
| `bundle install && bin/rails db:prepare` | first-time setup |
| `bin/rails server` | run app (localhost:3000) |
| `bin/rails user:create EMAIL=... PASSWORD=...` | create the login user (leading space: keep password out of shell history) |
| `bin/rails user:modify EMAIL=... PASSWORD=...` | change the password; ends every login |
| `bin/rspec` | full suite |
| `bin/rspec spec/lib/quick_add_spec.rb` | single file |
| `bin/rspec spec/lib/quick_add_spec.rb:42` | single example |
| `bin/rubocop` | lint (omakase) |
| `bin/rubocop -A` | lint + autocorrect |
| `bin/brakeman` | security scan |
| `bin/bundler-audit` | dependency vuln scan |
| `polycrap --path . --exclude 'spec/**' --exclude 'vendor/**' --exclude 'db/**' --exclude 'config/**' --lcov coverage/lcov.info` | CRAP scores; run `bin/rspec` first for `coverage/lcov.info`. Keep `--path .`: LCOV paths start with `./` and do not match `--path app`. JS has no coverage, so it scores as 0% |

Run `bin/rubocop` and `bin/rspec` locally before finishing — `.github/` has
only `dependabot.yml`, so no CI runs them for you.

## Architecture

Three grammars parse free text into structured data. Each lives in its own
class and computes independently of ActiveRecord:

- **`app/models/quick_add.rb`** (`QuickAdd.parse`): title ->
  `{ title:, priority:, due_date:, due_time:, project_name:, recurrence: }`.
  Run a fixed sequence of `extract_*!` methods; each mutates the title
  string in place and returns its own piece of data. Order matters —
  later extractors scan whatever text earlier ones left behind. Guard
  each extractor against overwriting an earlier result (see `date_span`,
  which runs `if !due_date`). To add a grammar: define a regex constant,
  write a `private_class_method` extractor, wire it into `self.parse`,
  and document the wiring point inline.
  Chronic already parses numeric US dates (`MM/DD/YYYY`, `MM-DD-YYYY`) —
  `NUMERIC_DATE_RE` is the gate, not Chronic. New separator/format support
  means extending that regex (it uses a backreference to enforce one
  separator per token, blocking ambiguous input like `9/15-2027`).
  Reschedule and quick-add both call `QuickAdd.parse`, so one regex change
  covers both — no separate reschedule-side fix needed.
- **`app/models/recurrence.rb`** (`Recurrence.parse` / `#next_from`):
  parses the `every(!)? (count)? unit` grammar (see README for examples).
  Fixed recurrence steps forward in whole intervals from the original due
  date, preserving phase. `:month`/`:quarter` advance by flat day-count
  (30/90-day multiples) — not calendar-month arithmetic, not 1st-of-month
  snapping (that anchoring was removed Sep 2026). Rolling recurrence (`!`)
  steps from completion time. Treat this as pure computation — no DB, no
  state; `Task#complete!` calls it.
- Reach for Chronic (the gem) only inside `quick_add.rb`'s `date_span`, for
  free-text date/time phrases ("next monday", "3pm"). Give the recurrence
  and `in X unit` grammars their own regex and duration math instead —
  see `specs/in-x-unit-design.md` for the reasoning.

Every controller requires login through the `Authentication` concern
(`app/controllers/concerns/authentication.rb`, Rails 8 generator, no
email password reset; `lib/tasks/user.rake` creates the user and changes
the password). Opt a public action out with
`allow_unauthenticated_access`. JSON requests get 401, not a login
redirect, so the reminder poll never becomes the post-login destination.
Scripts use the browser routes and login (session cookie + CSRF token);
there is no API token and no JSON API. See README "Scripted access" before
you add one.
The app may be served under a sub-path (`RAILS_RELATIVE_URL_ROOT=/todo`,
mounted in `config.ru`). Build URLs with route helpers in Ruby and
`appPath("/...")` (`app/javascript/app_path.js`) in JS — never a bare
`"/..."` literal.
Request and system specs sign in by default
(`spec/support/authentication_helpers.rb`); tag a group `signed_out: true`
to opt out.

Route all due-date writes through `Task` (`app/models/task.rb`): set
`due_date=`/`due_time=` (virtual setters), and let `compose_due_at`
(`before_validation`) combine them into `due_at` and derive `all_day`
(true when no time was given). Check `due_time` for `nil` to detect an
all-day due date — midnight is a valid clock time, not a signal by itself.

`return_to` (used to redirect back to the originating view after task
create/reschedule) is not inherited automatically — each view must pass it
explicitly through its create/reschedule form as a hidden field (see the
search view for the pattern). A view that omits it falls back to Inbox,
silently, not an error — check for this first if a redirect lands on the
wrong view.

Read `specs/` (not `spec/`, the RSpec suite) for design docs, slice plans,
and grill Q&A before changing a grammar; each new grammar gets its own
`<feature>-grill.md` + `<feature>-design.md` pair. Skip work estimates —
this project has no team to size work for.

## Conventions

- Write array literals with interior spaces: `[ a, b ]`, per
  `Layout/SpaceInsideArrayLiteralBrackets`.
- Write a failing spec first for every code change (TDD), then make it
  pass.

## Miscellaneious Notes

- There is no Jira tracking, so any PR's created should not worry about Jira
  ticket, team, or parent.

<!-- gortex:communities:start -->
## Codebase Overview (generated by Gortex)

- **Languages:** markdown (primary), bash, contract, css, erb, gitattributes, gitignore, image, javascript, js, ruby, text, toml, yaml
- **Most-referenced symbols:** `set_task` (35 usages), `rolling?` (12 usages), `addEventListener` (11 usages), `Task` (8 usages), `CompletedOccurrence` (7 usages), `set_label` (7 usages), `new` (7 usages), `classify` (7 usages), `set_project` (7 usages), `Project` (6 usages)
- **Graph size:** 1607 nodes, 3032 edges
- **Breakdown:** 12 builtins, 58 constants, 39 contracts, 438 docs, 232 files, 42 functions, 2 images, 172 methods, 10 packages, 8 tables, 46 types, 548 variables

## MANDATORY: Use Gortex MCP tools instead of Read/Grep/Glob

Gortex is running as an MCP server. You **MUST** prefer graph queries over file reads on every task in this repo — `search_symbols`, `find_usages`, `get_symbol_source`, `get_editing_context`, `smart_context`, `edit_symbol` / `edit_file` / `rename_symbol` / `batch_edit`. Hook posture is configurable; follow every Gortex hook instruction even when `Read` / `Grep` / `Glob` remain callable. The full per-tool catalog loads via `tools/list` — not restated here.

### Calibration: the graph narrows scope, source confirms behavior

The mandate above stands — but graph queries *narrow scope*, they do not *replace reading the implementation*. The graph tells you **where** the logic lives and **what** connects to it; the source tells you **how** it behaves. For the symbol you are about to change or depend on, read its full body with `get_symbol_source` — do not act on a one-line summary alone.

Be especially deliberate with **behavior-critical code** — database migrations, retry / fallback / error-recovery paths, compatibility shims, concurrency-sensitive sections, and the tests that pin them. For these, call `get_symbol_source` and read the real implementation; never pass `compress_bodies:true`, which elides exactly the branches that carry the risk. Reserve compressed bodies and graph summaries for breadth (surveying many symbols); use full source for the few you are about to commit to.

## Required workflow (every task on this repo)

These are not suggestions — run each step at the trigger.

1. Confirm the daemon is up with `index_health` (cheap liveness + scope). Call `graph_stats` only when you actually need node/edge counts or `per_repo` orientation — it returns a large payload and can block during warmup.
2. If `total_nodes` is 0, **call** `index_repository` with `"."` before anything else.
3. In multi-repo mode, **call** `get_active_project` to check scope; use `set_active_project` to switch.
4. Open a non-trivial task with `smart_context` for orientation. For a single known symbol or file, go straight to `search_symbols` / `get_symbol_source` — don't front-load `smart_context` before every read.
5. Before editing a file, **call** `get_editing_context` on it first.
6. Before changing any function signature, **call** `verify_change` to catch broken callers and interface implementors (cross-repo).
7. For any refactor, **call** `get_edit_plan` then `batch_edit` to apply atomically.
8. Verify with the project's real build/test. Reserve `check_guards` for guard-relevant changes and `get_test_targets` to find the tests covering a substantive change — not mechanically after every edit.

<!-- gortex:communities:end -->
