# Integrating `bloodkit`

Copy-paste recipes for wiring Layer 1 `bloodkit.*` packages into [`spine`](https://github.com/henriquemeireles7/spine), AI coding agents (Claude Code, Codex, Cursor), GitHub Actions, and sibling Blood repos (`clot`, `bloodbot`).

> **Schemas & Docs:** Capability manifest schema: [`schemas/capabilities.schema.json`](../schemas/capabilities.schema.json) · Product docs: `https://bloodkit.getzeny.app`

---

## 1. `spine` (Layer 3 Full-Stack Framework)

`spine` already composes `bloodkit.http`, `bloodkit.sqlite`, `bloodkit.mcp`, `bloodkit.vault`, `bloodkit.resilience`, `bloodkit.otel_sink`, and `bloodkit.proc` under one binary. Import `bloodkit.*` directly in a `spine` app only when you need an opt-in Layer 1 library (`bloodkit.extract`, `bloodkit.search`, `bloodkit.queue`, `bloodkit.crawl`, `bloodkit.visual`) without widening unused capabilities:

```blood
Package {
    name: "my_spine_app"
    version: "0.1.0"
    entry: "my_spine_app.main"
    toolchain: "0.0.23"
    caps: [.Fs, .Stdio, .Clock, .Net, .Random, .Scheduler]
    deps: [
        Dep { name: "bsqlite", source: .Blood, caps: [.Clock, .Fs, .Stdio] }
        Dep { name: "bloodkit.http", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/http" }, caps: [.Net, .Clock, .Random, .Scheduler, .Fs] }
        Dep { name: "bloodkit.sqlite", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/sqlite" }, caps: [.Fs, .Clock, .Random, .Stdio] }
        Dep { name: "bloodkit.search", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/search" }, caps: [.Fs, .Clock, .Random, .Stdio] }
    ]
    grants: [
        Grant { via: ["bloodkit.http", "tls"], caps: [.Fs] }
        Grant { via: ["bloodkit.http", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

---

## 2. Claude Code (`CLAUDE.md` & `SKILL.md`)

Add this block to your repository's `CLAUDE.md` so Claude Code discovers the `bloodkit` capability boundaries and runs read-only checks before editing:

```markdown
## Layer 1 Runtime (`bloodkit`)
- Read `skills/bloodkit/SKILL.md` and `schemas/capabilities.schema.json` before importing any `bloodkit.*` package.
- Run read-only verification first: `blood check && blood test && sh scripts/check-layer-wall.sh`.
- Keep pure packages (`bloodkit.color`, `bloodkit.tz`, `bloodkit.resilience_core`) strictly at `caps: []`.
- Never import Layer 2–4 repos (`freewill`, `bloodbot`, `openvein`, `hollyblood`, `spine`) from `bloodkit`.
```

---

## 3. Codex (`AGENTS.md`)

Drop this snippet into your workspace `AGENTS.md` for deterministic Codex runs:

```markdown
## `bloodkit` Verification Contract
1. Before modifying code, run `blood check && blood test && sh scripts/check-layer-wall.sh`.
2. Reuse existing `bloodkit.*` packages (`http`, `sqlite`, `mcp`, `vault`, `resilience`, `proc`, `otel_sink`) instead of rebuilding sockets, SQLite pragmas, or process runners.
3. Validate capability declarations against `schemas/capabilities.schema.json` and pin explicit tags in `package.blood`.
```

---

## 4. Cursor (`.cursor/rules/bloodkit.mdc`)

Save as `.cursor/rules/bloodkit.mdc` in your project:

```markdown
---
description: Layer 1 bloodkit package selection, capability grants, and verification rules
globs: ["**/*.blood", "**/package.blood", "**/workspace.blood"]
alwaysApply: false
---

- Prefer `bloodkit.http`, `bloodkit.sqlite`, `bloodkit.mcp`, `bloodkit.vault`, `bloodkit.resilience`, and `bloodkit.proc` over custom plumbing.
- Keep `caps` minimal in every `package.blood`; never widen pure `caps: []` packages.
- Add TLS transitive grants (`["bloodkit.http", "tls"]` and `["bloodkit.http", "tls.io"]`) whenever importing `bloodkit.http`.
- Verify every change with `blood check && blood test && sh scripts/check-layer-wall.sh`.
```

---

## 5. GitHub Actions (`.github/workflows/bloodkit-ci.yml`)

```yaml
name: bloodkit CI
on:
  push:
    branches: [main]
  pull_request:

jobs:
  check-and-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Verify Blood toolchain
        run: blood --version
      - name: Typecheck, test, and verify Layer 1 wall
        run: |
          blood check
          blood test
          sh scripts/check-layer-wall.sh
      - name: Run clot strict & secret scan (optional)
        if: ${{ hashFiles('clot.json') != '' }}
        run: |
          command -v clot >/dev/null && clot check . --strict --format json && clot secrets . --format json || true
```

---

## 6. Sibling Blood Repos (`clot` & `bloodbot`)

- **With [`clot`](https://github.com/henriquemeireles7/clot) (Layer 0):**
  `bloodkit` imports `clot.lib` (`caps: []`) for pure validators, and runs `clot check . --strict --format json && clot secrets . --format json` before any release tag.
- **With [`bloodbot`](https://github.com/henriquemeireles7/bloodbot) (Layer 2):**
  `bloodbot` consumes `bloodkit.http`, `bloodkit.sqlite`, `bloodkit.proc`, `bloodkit.vault`, and `bloodkit.otel_sink` to drive its local cockpit and worker pool. When adding a new shared runtime primitive needed by both `bloodbot` and another Layer 2 engine (`freewill`, `openvein`, `hollyblood`), land it once at Layer 1 in `bloodkit` and import upward.
