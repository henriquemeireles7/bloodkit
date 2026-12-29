# Changelog

All notable changes to `bloodkit` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed
- Standardized repository licensing to `Apache-2.0` across `LICENSE` and documentation.
- Upgraded `README.md` with clear Layer 1 positioning (`spine` vs. direct `bloodkit.*` imports), above-the-fold 60-second quickstart, and an AI Agent Contract section.
- Scrubbed personal paths from test fixtures in `bloodkit.extract` and `bloodkit.proc`.

### Added
- Standard open-source community and contributor files (`AGENTS.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CHANGELOG.md`, and `.github/ISSUE_TEMPLATE/`).
- Standalone `examples/quickstart/` package demonstrating `bloodkit.sqlite` without monorepo path dependencies.
- Pure-Blood `bloodkit.color`, `bloodkit.tz`, `bloodkit.resilience_core`, and `bloodkit.mcp_client` workspace packages.

## [0.3.0] - 2026-12-27

### Added
- 14 hardened Blood `0.0.23` runtime packages: `http`, `sqlite`, `mcp`, `proc`, `vault`, `otel_sink`, `browser`, `visual`, `resilience`, `extract`, `search`, `queue`, `crawl`, and `crawl_cli`.
- Hardened HTTP/1.1 + Keep-Alive + SSE + `std.sys.Poll` server with DNS-rebinding, Origin/CSRF, strict CSP, and `CL:0` smuggling protection.
- WAL SQLite opener with random `SipKey`, `user_version` migrations, `PreparedTx`, and batched prepared-statement inserts.
- Stdio and Streamable HTTP (`POST /mcp`) JSON-RPC 2.0 MCP server with Four-Stops `money_gated` / `auto_heal_allowed: false` annotations.
- Sandboxed subprocess runner (`run_sandboxed_env`, `spawn_detached`, `run_sandboxed_many`, env scrubbing, and `/proc` RSS measurement).
