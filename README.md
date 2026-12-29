[![BloodPkg](https://bloodpkg.org/badge/henriquemeireles7/bloodkit.svg)](https://bloodpkg.org/pkg/henriquemeireles7/bloodkit/)

<!-- standalone-oss-split: henriquemeireles7/bloodkit (Apache-2.0) from getzenyOS -->
<div align="center">

<img src="assets/bloodkit-logo.svg" alt="bloodkit" width="220">

<p><strong>18 hardened, zero-bloat Layer 1 native Blood runtime libraries—HTTP, SQLite WAL, MCP, Vault, Resilience, OTel, Proc, Browser, and more.</strong></p>

<p>
  <a href="LICENSE"><img alt="License: Apache-2.0" src="https://img.shields.io/badge/license-Apache--2.0-18191b"></a>
  <img alt="Blood 0.0.23" src="https://img.shields.io/badge/Blood-0.0.23-dc1f3a">
  <img alt="Layer 1" src="https://img.shields.io/badge/layer-1%20runtime-18191b">
  <img alt="Zero Telemetry" src="https://img.shields.io/badge/telemetry-zero-0f766e">
</p>

<p>
  <a href="#quickstart">Quickstart</a> ·
  <a href="#examples">Examples</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="docs/INTEGRATIONS.md">Integrations</a> ·
  <a href="schemas/capabilities.schema.json">Schema</a> ·
  <a href="#agent-skill">Agent Skill</a> ·
  <a href="#contributing">Contributing</a>
</p>

<img src="assets/demo-animated.svg" alt="bloodkit animated capabilities demo" width="840">

</div>

> [!NOTE]
> **Status & Trust:** Pre-1.0 (`v0.3.0`) on pinned [Blood `0.0.23`](https://blood-lang.org) with **zero telemetry** and compiler-enforced capability sets per package.
> Building a full web app? Start with [`spine`](https://github.com/henriquemeireles7/spine); import `bloodkit.*` directly when you want individual native libraries without framework coupling.

## Quickstart

Add `bloodkit.http` or `bloodkit.sqlite` to any standalone `package.blood` (pinned to `v0.3.0`), or run [`examples/quickstart/`](examples/quickstart/README.md):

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
    ]
}
```

Run the self-contained quickstart or full workspace check without touching your home directory:

```sh
cd examples/quickstart && blood pkg lock && blood check && blood run
# Or from repo root:
blood check && blood test && sh scripts/check-layer-wall.sh
```

## Examples

### 1. Hardened HTTP/1.1 + Keep-Alive + SSE Server (`bloodkit.http`)

Non-blocking `std.sys.Poll` server with DNS-rebinding, Origin/CSRF, strict CSP, and `CL:0` smuggling guards built in:

```blood
fn handle(req: bloodkit.http.HttpRequest) -> bloodkit.http.HttpResponse {
    if req.path == "/events" {
        return bloodkit.http.sse_response("ping", "{\"ok\":true}", "1")
    }
    let v = bloodkit.http.query_param(req.query, "v")
    bloodkit.http.json_response(200u16, "{\"ok\":true,\"path\":\"${req.path}\",\"v\":\"${v}\"}")
}

pub fn main() -> u8 needs { std.sys.Net, std.sys.Clock, std.sys.Poll } {
    let (listener, port) = try { bloodkit.http.bind_listener("127.0.0.1", 8080u16)? } catch { _ => return 1u8 }
    defer std.sys.Net.close_quiet(move listener)
    let cfg = bloodkit.http.ServerConfig { bind_host: "127.0.0.1", port: port }
    let _ = bloodkit.http.serve_loop(listener, cfg, 0u64, handle)
    0u8
}
```

### 2. WAL SQLite with Versioned Migrations & Batched Inserts (`bloodkit.sqlite`)

Opens a WAL database with a random `SipKey`, runs `user_version` migrations once, and reuses one prepared statement inside an atomic transaction:

```blood
pub fn init_store(path: str) -> u64 needs { std.sys.Fs, std.sys.Clock, std.sys.Random } fails { bsqlite.Error } {
    let db = bloodkit.sqlite.open_wal_db(path)?
    defer bsqlite.Database.close(move db)
    let migs: Vec<bloodkit.sqlite.Migration> = [
        bloodkit.sqlite.Migration { version: 1i64, sql: "CREATE TABLE items (id INTEGER PRIMARY KEY, title TEXT NOT NULL)" },
    ]
    let _ = bloodkit.sqlite.apply_migrations(mut db, migs.view_of())?
    let stats = bloodkit.sqlite.BusyStats {}
    let rows: Vec<Vec<bsqlite.OwnedVal>> = [[bloodkit.sqlite.sql_text("alpha")], [bloodkit.sqlite.sql_text("beta")]]
    bloodkit.sqlite.batch_insert_in_tx(mut db, "INSERT INTO items (title) VALUES (?1)", rows.view_of(), mut stats)?
}
```

### 3. Stdio MCP Server with Four-Stops Money Gate (`bloodkit.mcp`)

Serves JSON-RPC 2.0 MCP over stdio with pre-cached `initialize`/`tools/list` payloads and `money_gated` / `auto_heal_allowed: false` annotations:

```blood
fn dispatch(tool: str, args_json: str) -> bloodkit.mcp.McpResponse {
    if tool == "echo" { return bloodkit.mcp.mcp_ok("echo:${args_json}") }
    if tool == "billing_refund" { return bloodkit.mcp.mcp_tool_err("blocked pending human approval") }
    bloodkit.mcp.mcp_tool_err("unknown tool: ${tool}")
}

pub fn run_mcp() needs { std.sys.Stdio } {
    let tools: Vec<bloodkit.mcp.McpTool> = [
        bloodkit.mcp.McpTool { name: "echo", description: "Echo arguments" },
        bloodkit.mcp.McpTool { name: "billing_refund", description: "Issue a refund", money_gated: true, auto_heal_allowed: false },
    ]
    let srv = bloodkit.mcp.new_mcp_server(bloodkit.mcp.McpServerInfo { name: "my-mcp", version: "0.1.0" }, tools)
    bloodkit.mcp.run_stdio_loop(srv, dispatch)
}
```

## Architecture

`bloodkit` sits strictly at **Layer 1** of the Blood stack:

- **Below `bloodkit`:** Blood `std`, approved Blood registry libraries (`bsqlite`, `tls`, `brotli`, `pdf`, `xml`), and Layer 0 pure validators in [`clot`](https://github.com/henriquemeireles7/clot) (`clot.lib`, `caps: []`).
- **Inside `bloodkit`:** 3 pure zero-I/O packages (`color`, `tz`, `resilience_core` with `caps: []`) + 15 capability-scoped runtime packages.
- **Above `bloodkit`:** Layer 2 engines (`freewill`, `bloodbot`, `openvein`, `hollyblood`, `bloodui`, `bloodflows`, `bloodserver`), Layer 3 [`spine`](https://github.com/henriquemeireles7/spine), and Layer 4 apps—never imported back into `bloodkit` (enforced by [`scripts/check-layer-wall.sh`](scripts/check-layer-wall.sh)).

| Package | Path | Capabilities | Scope |
|---|---|---|---|
| `bloodkit.http` | `packages/http` | `[.Net, .Clock, .Random, .Scheduler, .Fs]` | Hardened HTTP/1.1 + Keep-Alive + SSE + `Poll` server, SSRF-safe client, non-blocking `ResponseReadBuf`, RFC 3986 URL helpers |
| `bloodkit.sqlite` | `packages/sqlite` | `[.Fs, .Clock, .Random, .Stdio]` | WAL `bsqlite` (`synchronous=NORMAL`, `temp_store=MEMORY`), `user_version` migrations, `PreparedTx`, strict nullable `row_opt_i64`, FTS5, batch inserts, random `SipKey` |
| `bloodkit.mcp` | `packages/mcp` | `[.Stdio]` | Stdio & Streamable HTTP (`POST /mcp`) JSON-RPC 2.0 MCP server, typed tool registry, Four-Stops money-gate middleware, OTel spans |
| `bloodkit.mcp_client` | `packages/mcp-client` | `[.Stdio, .Fs, .Env, .Process, .Clock]` | Sandboxed stdio MCP client built on `bloodkit.mcp` + `bloodkit.proc` |
| `bloodkit.proc` | `packages/proc` | `[.Fs, .Env, .Process, .Clock]` | Sandboxed subprocess runner (`run_sandboxed_env`, `spawn_detached`, `scrub_child_env`), shell blocking, timeout/kill, RSS measurement |
| `bloodkit.vault` | `packages/vault` | `[.Fs, .Random]` | Authenticated encryption at rest (`0600` atomic files, PBKDF2-HMAC-SHA256) + `redact_secrets` / `redact_log_lines` |
| `bloodkit.otel_sink` | `packages/otel-sink` | `[.Fs, .Clock, .Random, .Net, .Scheduler]` | Rotating JSONL OTel writer, batch reader, and p50/p95/p99 rollup engine |
| `bloodkit.browser` | `packages/browser` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | Pure native Blood CDP browser engine (`DevToolsActivePort`), fenced SSRF guard, `[ref=e1]` ARIA tree, LCS snapshot diff, zero-leak secret fill |
| `bloodkit.color` | `packages/color` | `[]` | Pure-Blood color parsing, luminance, and WCAG 2.2 AA contrast helpers |
| `bloodkit.tz` | `packages/tz` | `[]` | Pure-Blood IANA timezone offset and conversion primitives |
| `bloodkit.visual` | `packages/visual` | `[.Fs]` | Native PNG IHDR/CRC/pixel-diff, WCAG 2.2 AA contrast checker, and viewport QA harness |
| `bloodkit.resilience_core` | `packages/resilience-core` | `[]` | Pure-Blood backoff, sliding-window, `Retry-After`, and circuit-breaker algorithms |
| `bloodkit.resilience` | `packages/resilience` | `[.Clock, .Fs, .Random, .Stdio]` | Persistent rate limiter, bounded-LRU `KeyedSlidingWindow`, jitter retry runner, circuit breaker, and idempotency key store |
| `bloodkit.extract` | `packages/extract` | `[.Fs]` | Native PDF, DOCX, PPTX, XLSX, and HTML document extraction to clean text/Markdown |
| `bloodkit.search` | `packages/search` | `[.Fs, .Clock, .Random, .Stdio]` | SQLite FTS5 BM25 full-text search index with fast term-union queries |
| `bloodkit.queue` | `packages/queue` | `[.Fs, .Clock, .Random, .Stdio]` | Persistent SQLite job queue with leases, retries, dead-letter tracking, and indexed pruning |
| `bloodkit.crawl` | `packages/crawl` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | Clean-room native web crawler, Markdown extractor, sitemap/link frontier, SQLite cache, and fenced browser rendering |
| `bloodkit.crawl_cli` | `packages/crawl-cli` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | CLI & MCP binary entrypoint (`bloodkit.crawl_cli.main`) for `bloodkit.crawl` |

## Agent Skill

`bloodkit` ships a dedicated agent skill at [`skills/bloodkit/SKILL.md`](skills/bloodkit/SKILL.md), wired from [`AGENTS.md`](AGENTS.md) and [`CLAUDE.md`](CLAUDE.md).

**One-line paste prompt for Claude Code, Codex, Gemini, or Cursor (read-only first):**

> Read `skills/bloodkit/SKILL.md` and `AGENTS.md`, run `blood check && blood test && sh scripts/check-layer-wall.sh` first without modifying files, then report the matching `bloodkit.*` package, minimal `caps`, and exact `package.blood` dependency block for my task.

## Platform & Prerequisites

| Requirement | Supported / Version | Notes |
|---|---|---|
| OS & Arch | Linux (`x86_64`, `aarch64`), macOS (`arm64`) | Native compiled binaries; zero Electron, Node, Python, or Docker runtime |
| Blood toolchain | `0.0.23` ([`blood-toolchain.toml`](blood-toolchain.toml)) | Verify with `blood --version` |
| C toolchain | Clang 16+ | Used by Blood native codegen and `bsqlite` |
| Local gate (optional) | [`clot`](https://github.com/henriquemeireles7/clot) | Sub-100 ms anti-cheat lint + secret scan |

## Troubleshooting & FAQ

- **Capability grant error when importing `bloodkit.http`:** Add the TLS transitive grants in your `package.blood`: `Grant { via: ["bloodkit.http", "tls"], caps: [.Fs] }` and `Grant { via: ["bloodkit.http", "tls.io"], caps: [.Fs, .Net] }`.
- **SQLite `SQLITE_BUSY` under concurrent writers:** Open via `bloodkit.sqlite.open_wal_db(path)` (sets WAL + busy timeout automatically) and wrap multi-row writes in `with_immediate_tx` or `batch_insert_in_tx`.
- **`check-layer-wall.sh` fails on a new dependency:** Move shared logic down to Layer 0/1 instead of importing Layer 2+ repos (`freewill`, `spine`, `bloodui`, etc.) from `bloodkit`.
- **Do I need Chromium installed for `bloodkit`?** Only if you run live browser tests in `packages/browser` or `packages/crawl`; the other 16 packages have zero browser dependency.

## Repository Map

| Path | Purpose |
|---|---|
| [`workspace.blood`](workspace.blood) | Workspace manifest pinning all 18 member packages and Blood `0.0.23` |
| `packages/` | 18 independent `bloodkit.*` packages (each with its own `package.blood` and unit tests) |
| [`examples/`](examples/README.md) | Standalone runnable examples with zero monorepo relative paths |
| [`docs/INTEGRATIONS.md`](docs/INTEGRATIONS.md) | Copy-paste setup for `spine`, Claude Code, Codex, Cursor, GitHub Actions, `clot`, and `bloodbot` |
| [`schemas/capabilities.schema.json`](schemas/capabilities.schema.json) | Draft 2020-12 JSON Schema for Layer 1 package capability declarations |
| [`skills/bloodkit/SKILL.md`](skills/bloodkit/SKILL.md) | Reusable AI agent skill (package selection, imports, Layer 1 invariants) |
| [`scripts/check-layer-wall.sh`](scripts/check-layer-wall.sh) | Mechanical Layer 1 dependency-wall check |
| [`AGENTS.md`](AGENTS.md) / [`CLAUDE.md`](CLAUDE.md) | Agent contract and build/verify commands |

## Blood Ecosystem (`Apache-2.0`)

| Repository | Layer | Role |
|---|---|---|
| [`clot`](https://github.com/henriquemeireles7/clot) | Layer 0 | Sub-100 ms local CI gate, anti-cheat linter, secret scanner, issue board, and merge queue |
| [**`bloodkit`**](https://github.com/henriquemeireles7/bloodkit) | Layer 1 | 18 hardened native Blood runtime libraries (`http`, `sqlite`, `mcp`, `vault`, `resilience`, `otel_sink`, `proc`, `browser`, `visual`, and more) |
| [`bloodbot`](https://github.com/henriquemeireles7/bloodbot) | Layer 2 | Subscription-native internal agent cockpit, Kanban board, and distributed worker pool |
| [`freewill`](https://github.com/henriquemeireles7/freewill) | Layer 2 | Headless decision ledger, For-You ranking, CRM, Four-Stops money locks, and OTel telemetry |
| [`openvein`](https://github.com/henriquemeireles7/openvein) | Layer 2 | Pure-Blood LLM router and minimalist Pi agent loop for commercial apps and local models |
| [`hollyblood`](https://github.com/henriquemeireles7/hollyblood) | Layer 2 | 100% headless video editing, BYO-key AI media generation, and 3D motion graphics engine |
| [`bloodui`](https://github.com/henriquemeireles7/bloodui) | Layer 2 | Headless and styled UI primitives, WCAG 2.2 AA themes, and static Website/Blog/Docs kit |
| [`bloodflows`](https://github.com/henriquemeireles7/bloodflows) | Layer 2 | Headless transactional workflow engine, 30 reusable business blueprints, and SQLite/UI adapters |
| [`bloodserver`](https://github.com/henriquemeireles7/bloodserver) | Layer 2 | Self-hosted fleet control plane: distributed compute balancer, SSH deployer, and storage cleaner |
| [`spine`](https://github.com/henriquemeireles7/spine) | Layer 3 | Opinionated, single-binary full-stack Blood framework composing Layers 0–2 |

## Contributing

Contributions, benchmarks, and bug reports are welcome—read [`CONTRIBUTING.md`](CONTRIBUTING.md), our [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md), and [`SECURITY.md`](SECURITY.md) before opening a pull request.

## License

[Apache-2.0](LICENSE)
