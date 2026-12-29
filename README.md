# bloodkit

[![Release v0.3.1](https://img.shields.io/badge/release-v0.3.1-dc1f3a)](https://github.com/henriquemeireles7/bloodkit/releases/tag/v0.3.1)
![Blood 0.0.23](https://img.shields.io/badge/Blood-0.0.23-dc1f3a)
![19 Packages](https://img.shields.io/badge/packages-19-18191b)
[![License: MIT](https://img.shields.io/badge/license-MIT-18191b)](LICENSE)

Battle-tested, zero-bloat native [Blood](https://blood-lang.org) (`0.0.23`, pinned via [`blood-toolchain.toml`](blood-toolchain.toml)) runtime and I/O libraries shared across `bloodbot`, `freewill`, `getzeny`, and external Blood applications.

Pure zero-I/O validators (`caps: []`) live in [`clot.lib`](https://github.com/henriquemeireles7/clot); `bloodkit` provides the hardened `.Net`, `.Fs`, `.Process`, and SQLite runtime layer on top.

## Install (`v0.3.1`)

Add the packages you need to `package.blood`, pinned to tag `v0.3.1`:

```blood
Package {
    name: "my_service"
    version: "0.1.0"
    entry: "my_service.main"
    toolchain: "0.0.23"
    caps: [.Fs, .Stdio, .Clock, .Net, .Random, .Scheduler]
    deps: [
        Dep { name: "bsqlite", source: .Blood, caps: [.Clock, .Fs, .Stdio] }
        Dep { name: "bloodkit.http", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.1", path: "packages/http" }, caps: [.Net, .Clock, .Random, .Scheduler, .Fs] }
        Dep { name: "bloodkit.sqlite", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.1", path: "packages/sqlite" }, caps: [.Fs, .Clock, .Random, .Stdio] }
        Dep { name: "bloodkit.mcp", source: .Git { url: "https://github.com/henriquemeireles7/bloodkit.git", tag: "v0.3.1", path: "packages/mcp" }, caps: [.Stdio] }
    ]
}
```

Then lock and type-check dependencies:

```sh
blood pkg lock && blood check
```

## Quick Examples

### 1. Hardened HTTP/1.1 + Keep-Alive + SSE Server (`bloodkit.http`)

Non-blocking `std.sys.Poll` server with DNS-rebinding, CSRF/Origin, strict CSP, and `CL:0` smuggling guards:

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

### 2. WAL SQLite with Migrations & Batched Transactions (`bloodkit.sqlite`)

Opens a WAL database with a random `SipKey`, runs `user_version` migrations once, and reuses a prepared statement inside one atomic transaction:

```blood
pub fn init_store(path: str) -> u64 needs { std.sys.Fs, std.sys.Clock, std.sys.Random } fails { bsqlite.Error } {
    let db = bloodkit.sqlite.open_wal_db(path)?
    defer bsqlite.Database.close(move db)

    let migs: Vec<bloodkit.sqlite.Migration> = [
        bloodkit.sqlite.Migration {
            version: 1i64,
            sql: "CREATE TABLE items (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL)",
        },
    ]
    let _ = bloodkit.sqlite.apply_migrations(mut db, migs.view_of())?

    let stats = bloodkit.sqlite.BusyStats {}
    let rows: Vec<Vec<bsqlite.OwnedVal>> = [
        [bloodkit.sqlite.sql_text("alpha")],
        [bloodkit.sqlite.sql_text("beta")],
    ]
    bloodkit.sqlite.batch_insert_in_tx(mut db, "INSERT INTO items (title) VALUES (?1)", rows.view_of(), mut stats)?
}
```

### 3. Stdio MCP Server with Four-Stops Money Gate (`bloodkit.mcp`)

Serves JSON-RPC 2.0 MCP over stdio with pre-cached `initialize`/`tools/list` payloads and `money_gated` / `auto_heal_allowed: false` annotations:

```blood
fn dispatch(tool: str, args_json: str) -> bloodkit.mcp.McpResponse {
    if tool == "echo" { return bloodkit.mcp.mcp_ok("echo:${args_json}") }
    if tool == "billing_refund" { return bloodkit.mcp.mcp_tool_err("blocked pending founder approval") }
    bloodkit.mcp.mcp_tool_err("unknown tool: ${tool}")
}

pub fn run_mcp() needs { std.sys.Stdio } {
    let tools: Vec<bloodkit.mcp.McpTool> = [
        bloodkit.mcp.McpTool { name: "echo", description: "Echo arguments" },
        bloodkit.mcp.McpTool {
            name: "billing_refund",
            description: "Issue a customer refund",
            money_gated: true,
            auto_heal_allowed: false,
        },
    ]
    let srv = bloodkit.mcp.new_mcp_server(
        bloodkit.mcp.McpServerInfo { name: "my-mcp", version: "0.1.0" },
        tools,
    )
    bloodkit.mcp.run_stdio_loop(srv, dispatch)
}
```

## Packages

| Package | Path | Capabilities | Scope |
|---|---|---|---|
| `bloodkit.http` | `packages/http` | `[.Net, .Clock, .Random, .Scheduler, .Fs]` | Hardened HTTP/1.1 + Keep-Alive + SSE + `Poll` server (`serve_loop_with_stats`, `serve_poll_loop_ctx`, pre-body head guards, async deferrals, per-response CSP), IPv6/`NetworkPolicy` SSRF-safe & streaming TLS/SSE client, `WireOptions`, HMAC webhook verifier, `url_encode`/`url_encode_form` |
| `bloodkit.sqlite` | `packages/sqlite` | `[.Fs, .Clock, .Random, .Stdio]` | Hardened `bsqlite` WAL + `open_wal_db_trusted` + `open_memory_image` + `user_version` & tracked-table migrations + scoped nested transactions + `clot.lib.sqlguard` readonly guard + FTS5 + batch inserts + random `SipKey` |
| `bloodkit.mcp` | `packages/mcp` | `[.Stdio]` | High-speed stdio & Streamable HTTP (`POST /mcp`, bearer auth, per-call tool filter) JSON-RPC 2.0 MCP server + typed tool registry + Four-Stops money-gate middleware + OTel spans |
| `bloodkit.mcp_client` | `packages/mcp-client` | `[.Stdio, .Fs, .Env, .Process, .Clock]` | Hardened linear `McpStdioClient` (`open`, `list_tools`, `call_tool`, `close`) with `bloodkit.proc` allowlist & env scrubbing, buffered JSON-RPC framing, timeouts, and output caps |
| `bloodkit.proc` | `packages/proc` | `[.Fs, .Env, .Process, .Clock]` | Sandboxed subprocess runner (`run_sandboxed_env`, `run_sandboxed_many` worker pool, `scrubbed_command`, `spawn_detached`, `resolve_in_root` symlink-safe path jail, `scrub_child_env`, signal exit codes, RSS measurement) |
| `bloodkit.fs` | `packages/fs` | `[.Fs, .Env, .Random]` | Validated `TMPDIR` resolver (`temp_dir`, `temp_path`, `temp_path_in`), 128-bit CSPRNG suffixes, and linear `O_CREAT\|O_EXCL` `0600` `TempFile` & recursive `TempDir` cleanup guards |
| `bloodkit.vault` | `packages/vault` | `[.Fs, .Random]` | Authenticated encryption at rest + `0600` file vault + fast secret & log-line redaction (`redact_secrets_with`, typed markers, key=value & custom prefix redaction) |
| `bloodkit.otel_sink` | `packages/otel-sink` | `[.Fs, .Clock, .Random]` | Rotating JSONL OTel writer, canonical `freewill.otel.v1` schema, W3C `traceparent` parser, SSRF-fenced HTTP batch push sink, and fast p50/p95/p99 rollups |
| `bloodkit.browser` | `packages/browser` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | Pure native Blood CDP browser engine (`DevToolsActivePort` launcher, fenced SSRF guard with binary subresources, `[ref=e1]` ARIA tree formatter, LCS snapshot diff, isolated profiles, zero-leak secret fill) |
| `bloodkit.color` | `packages/color` | `[]` | Zero-capability (`wasm32`-safe) sRGB hex parser, relative luminance, and WCAG 2.2 AA/AAA contrast math |
| `bloodkit.tz` | `packages/tz` | `[]` | Zero-capability full 598-zone IANA timezone & DST converter (`local_to_utc`, `utc_to_local`, Northern & Southern Hemisphere rules, gap/overlap policies) |
| `bloodkit.visual` | `packages/visual` | `[.Fs]` | Native PNG IHDR/CRC inspection, `encode_png_rgba` RGBA8 PNG encoder, pixel-diff, WCAG 2.2 AA contrast checker, and viewport QA harness |
| `bloodkit.resilience_core` | `packages/resilience-core` | `[]` | Zero-capability `CircuitBreaker`, `TokenBucket`, bounded-LRU `KeyedSlidingWindow` (`peek`/`clear`), and `Retry-After` parser |
| `bloodkit.resilience` | `packages/resilience` | `[.Clock, .Fs, .Random, .Stdio]` | Persistent SQLite-backed rate limiter, exponential backoff + jitter retry runner, idempotency key store, and re-exports of `bloodkit.resilience_core` |
| `bloodkit.extract` | `packages/extract` | `[.Fs]` | Native PDF, DOCX, PPTX, XLSX, and HTML document extraction to clean text/Markdown |
| `bloodkit.search` | `packages/search` | `[.Fs, .Clock, .Random, .Stdio]` | SQLite FTS5 BM25 full-text search index with fast term-union queries |
| `bloodkit.queue` | `packages/queue` | `[.Fs, .Clock, .Random, .Stdio]` | Persistent SQLite job queue with leases, retries, dead-letter tracking, and indexed pruning |
| `bloodkit.crawl` | `packages/crawl` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | Clean-room native web crawler, Markdown extractor, sitemap/link frontier, SQLite cache, and fenced browser rendering |
| `bloodkit.crawl_cli` | `packages/crawl-cli` | `[.Fs, .Env, .Stdio, .Clock, .Process, .Net, .Random, .Scheduler]` | CLI & MCP binary entrypoint (`bloodkit.crawl_cli.main`) for `bloodkit.crawl` |

## Run Workspace Tests

From the repository root:

```sh
blood check && blood test
```

Verify the Layer 2 dependency wall:

```sh
sh scripts/check-layer-wall.sh
```

## The Blood Stack

Compiled native [Blood](https://blood-lang.org) (`0.0.23`) tools for autonomous engineering—zero Electron, zero Node/Python runtime bloat, embedded `bsqlite`.

| Project | Role | Access / License |
|---|---|---|
| [`clot`](https://github.com/henriquemeireles7/clot) | Sub-100 ms local CI gate, anti-cheat linter, warm worktree pool, merge queue & `clot issue` board | Public OSS · MIT |
| [**`bloodkit`**](https://github.com/henriquemeireles7/bloodkit) | Shared native runtime & I/O libraries (`http`, `sqlite`, `mcp`, `proc`, `vault`, `otel_sink`, `browser`, `visual`, `resilience`) | Public OSS · MIT |
| [`bloodbot`](https://github.com/henriquemeireles7/bloodbot) | Subscription-native AI Agent OS (Claude, Codex, Gemini, OpenCode) with Mission Control & MCP bridge | Public OSS · MIT |
| [`freewill`](https://github.com/henriquemeireles7/freewill) | Headless autonomous MCP orchestrator, OTel collector, sequential A/B engine & Four-Stops governor | Public · BSL 1.1 → AGPLv3 |
| [`bloodspine`](https://github.com/henriquemeireles7/bloodspine) | Production Blood app spine (`packages/*`), live deploy pack (`ops/`), and `starter-app` scaffolder | Public OSS · *(confirm license)* |
| [`decisions`](https://github.com/henriquemeireles7/decisions) | Standalone Blood + macOS Decision & Taste cockpit powered by headless `freewill` | Private · Commercial |

## License

[MIT](LICENSE)
