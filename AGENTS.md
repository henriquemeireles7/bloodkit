# Agent Contract (`bloodkit`)

Instructions for coding agents (Claude Code, Codex, Gemini, Cursor, OpenCode) working in this repository. For human contributor guidelines and fork PR workflow, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Build & Verify Commands

Toolchain: Blood version pinned in [`blood-toolchain.toml`](blood-toolchain.toml) + Clang 16+.

```sh
blood check
blood test
sh scripts/check-layer-wall.sh
clot check . --strict --format json
clot secrets . --format json
```

## Non-Negotiable Invariants

1. **Strict Layer 1 boundary.** Never import higher layers (`spine`, `freewill`, `bloodbot`, `bloodui`, `bloodflows`, or any commercial app). Pure packages (`color`, `tz`, `resilience_core`) must stay `caps: []`.
2. **Minimal capability discipline.** Never widen `caps` in any `package.blood` without a clear runtime need and matching tests. Keep `bloodkit` small, boring, and composable.
3. **Never weaken checks to pass.** Do not skip tests, relax security/SSRF/injection assertions, or silence compiler/linter warnings without fixing the root cause.
4. **Zero leaked secrets or personal paths.** Never commit `.env` files, keys, tokens, or workstation-specific home paths or private hostnames in source, tests, docs, or examples. Use `/tmp/bloodkit-test/...` or `std.r#test.TempDir` in tests.
5. **Fail-closed I/O & sandboxing.** Preserve SSRF guards in `http`/`browser`, env scrubbing and shell blocking in `proc`, path-traversal guards in `extract`, and WAL busy-retry safety in `sqlite`.

## Pull Requests & Commits

- Use Conventional Commits (`feat:`, `fix:`, `perf:`, `refactor:`, `docs:`, `test:`, `chore:`).
- Add a focused regression test for every bug fix and run `blood check && blood test` before opening a PR.
- Keep standalone examples under `examples/` free of monorepo `../../` paths.
