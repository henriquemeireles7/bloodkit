# bloodkit

Battle-tested, zero-bloat native Blood (`0.0.23`) runtime and I/O libraries shared across `bloodbot`, `freewill`, `getzeny`, and external Blood applications.

Pure zero-I/O validators (`caps: []`) live in [`clot.lib`](https://github.com/henriquemeireles7/clot); `bloodkit` provides the hardened `.Net`, `.Fs`, `.Process`, and SQLite runtime layer on top.

## Packages

| Package | Scope |
|---|---|
| `bloodkit.http` | Hardened HTTP/1.1 + Keep-Alive + SSE + `Poll` server & SSRF-safe client (Host DNS-rebinding, CSRF/Origin/Referer, strict CSP, `CL:0` fix, body caps) |
| `bloodkit.sqlite` | Hardened `bsqlite` WAL + `synchronous=NORMAL` + `temp_store=MEMORY` + `user_version` migrations + FTS5 + multi-row batch inserts + random `SipKey` |
| `bloodkit.mcp` | High-speed stdio JSON-RPC 2.0 MCP server/client + typed tool registry + zero-arg fast path + Four-Stops money-gate middleware + OTel spans |
| `bloodkit.proc` | Sandboxed subprocess runner (`scrub_child_env`, executable/subcommand allowlist, arg validation, timeout/kill, RSS measurement) |
| `bloodkit.vault` | Authenticated encryption at rest + `0600` file vault + zero-leak secret handling |
| `bloodkit.otel_sink` | Rotating JSONL OTel writer, batch reader, and fast p50/p95/p99 rollup engine (`freewill.otel.v1` compatible) |
| `bloodkit.browser` | Pure native Blood CDP browser engine (`DevToolsActivePort` launcher, low-memory Chromium flags, `[ref=e1]` ARIA tree formatter, LCS snapshot diff, isolated profiles, zero-leak secret fill, SSRF guard) |
| `bloodkit.visual` | Native PNG IHDR/CRC/pixel-diff, WCAG 2.2 AA contrast checker, and viewport QA harness |
| `bloodkit.resilience` | Persistent rate limiter, exponential backoff + jitter retry runner, circuit breaker, and idempotency key store |
