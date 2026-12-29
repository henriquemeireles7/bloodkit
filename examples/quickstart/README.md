# bloodkit Standalone Quickstart

Minimal standalone Blood package demonstrating `bloodkit.sqlite` with zero monorepo relative paths:

- Opens an in-memory `bsqlite` database via `bloodkit.sqlite.open_memory_db()`
- Applies a versioned schema migration via `bloodkit.sqlite.apply_migrations()`
- Inserts rows atomically with `bloodkit.sqlite.batch_insert_in_tx()`
- Queries the table and emits a single JSON line to stdout

## Run in < 60 Seconds

Requires the Blood `0.0.23` toolchain (`blood --version`).

```sh
cd examples/quickstart
blood pkg lock
blood check
blood run
```

Expected stdout:

```json
{"ok":true,"migrations_applied":1,"rows_inserted":2,"first_item":"alpha"}
```
