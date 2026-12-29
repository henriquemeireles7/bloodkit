---
name: bloodkit
description: Use when building, importing, or modifying Layer 1 native Blood runtime libraries (http, sqlite, mcp, vault, resilience, otel_sink, proc, browser, visual, extract, search, queue, crawl) in bloodkit or consuming bloodkit.* packages directly.
---

# bloodkit Agent Skill

`bloodkit` is the Layer 1 suite of 18 hardened, zero-bloat native [Blood](https://blood-lang.org) (`0.0.23`) runtime libraries.

## When to Use `bloodkit` vs. `spine`

- **Use `spine`** (`https://github.com/henriquemeireles7/spine`) when building a full Blood web application with auth, jobs, payments, UI, and workflows—`spine` already composes `bloodkit` underneath.
- **Use `bloodkit.*` directly** when building standalone CLI tools, MCP servers, daemons, crawlers, or Layer 2 engines that want individual native packages with minimal declared capabilities.
- **Use `clot.lib`** (`https://github.com/henriquemeireles7/clot`) for pure zero-I/O validators (`caps: []`) shared at Layer 0.

## Package Catalog (18 Packages)

| Package | Path | Capabilities | Purpose |
|---|---|---|---|
| `bloodkit.http` | `packages/http` | `[.Net, .Clock, .Random, .Scheduler, .Fs]` | Hardened HTTP/1.1 + Keep-Alive + SSE + `Poll` server, SSRF-safe client, RFC 3986 URL helpers |
| `bloodkit.sqlite` | `packages/sqlite` | `[.Fs, .Clock, .Random, .Stdio]` | WAL `bsqlite`, `user_version` migrations, `PreparedTx`, batch inserts, FTS5, random `SipKey` |
| `bloodkit.mcp` | `packages/mcp` | `[.Stdio]` | Stdio & Streamable HTTP (`POST /mcp`) JSON-RPC 2.0 MCP server + Four-Stops money gate |
| `bloodkit.mcp_client` | `packages/mcp-client` | `[.Stdio, .Fs, .Env, .Process, .Clock]` | Sandboxed stdio MCP client built on `bloodkit.mcp` + `bloodkit.proc` |
| `bloodkit.proc` | `packages/proc` | `[.Fs, .Env, .Process, .Clock]` | Sandboxed subprocess runner, env scrubbing, shell blocking, timeout/kill, RSS measurement |
| `bloodkit.vault` | `packages/vault` | `[.Fs, .Random]` | Authenticated encryption at rest (`0600` atomic files) + `redact_secrets` / `redact_log_lines` |
| `bloodkit.otel_sink` | `packages/otel-sink` | `[.Fs, .Clock, .Random, .Net, .Scheduler]` | Rotating JSONL OTel writer, batch reader, and p50/p95/p99 rollup engine |
| `bloodkit.browser` | `packages/browser` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | Pure native Blood CDP browser engine, fenced SSRF guard, ARIA tree & LCS snapshot diff |
| `bloodkit.color` | `packages/color` | `[]` | Pure-Blood color parsing, luminance, and WCAG 2.2 AA contrast math |
| `bloodkit.tz` | `packages/tz` | `[]` | Pure-Blood IANA timezone offset and conversion primitives |
| `bloodkit.visual` | `packages/visual` | `[.Fs]` | Native PNG IHDR/CRC/pixel-diff, WCAG 2.2 AA checker, and viewport QA harness |
| `bloodkit.resilience_core` | `packages/resilience-core` | `[]` | Pure-Blood backoff, sliding-window, `Retry-After`, and circuit-breaker math |
| `bloodkit.resilience` | `packages/resilience` | `[.Clock, .Fs, .Random, .Stdio]` | Persistent rate limiter, bounded-LRU sliding window, jitter retry, idempotency store |
| `bloodkit.extract` | `packages/extract` | `[.Fs]` | Native PDF, DOCX, PPTX, XLSX, and HTML extraction to clean text/Markdown |
| `bloodkit.search` | `packages/search` | `[.Fs, .Clock, .Random, .Stdio]` | SQLite FTS5 BM25 full-text search index |
| `bloodkit.queue` | `packages/queue` | `[.Fs, .Clock, .Random, .Stdio]` | Persistent SQLite job queue with leases, retries, dead-letter tracking, and pruning |
| `bloodkit.crawl` | `packages/crawl` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | Native web crawler, Markdown extractor, sitemap frontier, SQLite cache, fenced rendering |
| `bloodkit.crawl_cli` | `packages/crawl-cli` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | CLI & MCP binary entrypoint (`bloodkit.crawl_cli.main`) for `bloodkit.crawl` |

## Exact `package.blood` Import Snippets

Import only the packages your binary needs, pinned to a release tag (`v0.3.0`) or commit `rev`:

```blood
Package {
    name: "my_service"
    version: "0.1.0"
    entry: "my_service.main"
    toolchain: "0.0.23"
    caps: [.Fs, .Stdio, .Clock, .Net, .Random, .Scheduler]
    deps: [
        Dep { name: "bsqlite", source: .Blood, caps: [.Clock, .Fs, .Stdio] }
        Dep { name: "bloodkit.http", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/http" }, caps: [.Net, .Clock, .Random, .Scheduler, .Fs] }
        Dep { name: "bloodkit.sqlite", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/sqlite" }, caps: [.Fs, .Clock, .Random, .Stdio] }
        Dep { name: "bloodkit.mcp", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/mcp" }, caps: [.Stdio] }
        Dep { name: "bloodkit.vault", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.0", path: "packages/vault" }, caps: [.Fs, .Random] }
    ]
    grants: [
        Grant { via: ["bloodkit.http", "tls"], caps: [.Fs] }
        Grant { via: ["bloodkit.http", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

## Layer 1 Invariants (Non-Negotiable)

1. **Strict downward dependency wall:** `bloodkit` may depend only on Blood `std`, approved Blood registry deps (`bsqlite`, `tls`, `brotli`, `pdf`, `xml`), `clot.lib` (Layer 0), and peer `bloodkit.*` packages. Never import Layer 2–4 repos (`freewill`, `bloodbot`, `bloodui`, `bloodflows`, `openvein`, `hollyblood`, `bloodserver`, `spine`, or any app).
2. **Pure packages stay `caps: []`:** `bloodkit.color`, `bloodkit.tz`, and `bloodkit.resilience_core` must never declare I/O capabilities.
3. **Minimal capability sets:** Never widen `caps` in any `package.blood` without a documented runtime requirement and unit test.
4. **Fail-closed security:** Preserve DNS-rebinding/Origin/CSP/SSRF guards in `http` and `browser`, env scrubbing and shell blocking in `proc`, symlink/`..` rejection and `0600` atomic writes in `vault`, path-traversal checks in `extract`, and WAL busy-retry safety in `sqlite`.
5. **Zero leaked paths or secrets:** Never commit `.env`, keys, tokens, or workstation-specific paths. Use `std.r#test.TempDir` or `/tmp/bloodkit-test/...` in tests.

## Read-Only First Verification Workflow

Always run read-only checks before and after editing any package:

```sh
blood check
blood test
sh scripts/check-layer-wall.sh
```

If `clot` is installed locally, also run:

```sh
clot check . --strict --format json
clot secrets . --format json
```

## Integrations & Schemas

- Copy-paste setup for `spine`, Claude Code, Codex, Cursor, GitHub Actions, `clot`, and `bloodbot`: [`docs/INTEGRATIONS.md`](../../docs/INTEGRATIONS.md)
- Layer 1 capability manifest JSON Schema: [`schemas/capabilities.schema.json`](../../schemas/capabilities.schema.json)
