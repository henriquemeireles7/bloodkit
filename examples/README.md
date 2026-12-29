# Examples

Runnable, standalone examples demonstrating `bloodkit` packages without monorepo relative paths.

| Example | Packages Used | What It Demonstrates | Run |
|---|---|---|---|
| [`quickstart/`](quickstart/README.md) | `bloodkit.sqlite` | In-memory SQLite database, `user_version` migrations, batched transactional insert, and deterministic JSON output | `cd examples/quickstart && blood pkg lock && blood check && blood run` |

## Prerequisites

- Blood toolchain pinned in [`blood-toolchain.toml`](../blood-toolchain.toml) (`0.0.23`)
- Clang 16+

Every example under `examples/` is self-contained and safe to run without modifying your home directory or system configuration.
