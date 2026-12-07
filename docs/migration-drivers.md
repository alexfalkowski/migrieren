# 🚚 Migration drivers

## 🚚 Supported drivers

The [source drivers](../internal/migrate/source/source.go) support
`file://...` for local migrations and `github://...` for migrations hosted
in a GitHub repository. The [database driver](../internal/migrate/database/database.go)
accepts Postgres URLs with the `pgx5://` scheme and rewrites them to
`postgres://` internally. Adding a source or database kind requires wiring its
driver in code.

## 🔎 How Migrieren resolves a migration

The API accepts a logical database name such as `postgres`. The service then:

1. Looks that name up in [`migrate.databases`](operations.md#%EF%B8%8F-migration-database-entries).
2. Reads the configured `source` value through its filesystem abstraction.
3. Reads the configured `dsn.source` value through the same abstraction.
4. Passes the resolved source URL and database URL to the core migrator.

Both `source` and `dsn.source` can reference files or other resolvable inputs.

The resolver accepts the shared go-service source-string forms:

- `env:NAME`: reads the value of environment variable `NAME`. An omitted or
  unset variable fails resolution; an explicitly empty variable resolves to an
  empty value.
- `file:<path>`: reads the file at `<path>`. Relative paths are resolved from
  the server process working directory.
- any other value: used as the literal migration source URL or database URL.

## 🐙 GitHub migration sources

GitHub sources use this URL shape:

```text
github://[user:personal-access-token@]owner/repository[/path][#ref]
```

- Without user information, the repository is read without authentication.
- For an authenticated source, GitHub requests use the personal access
  token from the URL. The username is ignored.
- The optional path selects a migration directory within the repository.
- The optional fragment selects a branch, tag, or commit SHA. When omitted,
  GitHub's default branch is used.

The migration directory is listed when the source opens. Store tokens in a
local or CI secret. For feature tests, follow the
[GitHub fixture setup](development.md#-github-migration-fixture).

## 🐘 Postgres URL options

Postgres targets use `pgx5://...` URLs. In addition to normal Postgres
connection parameters, Migrieren recognizes these migration-driver query
parameters:

- `x-migrations-table`: migration table name. When omitted, the upstream driver
  default is used.
- `x-migrations-table-quoted`: boolean. When `true`, `x-migrations-table` must
  include surrounding double quotes.
- `x-statement-timeout`: statement timeout in milliseconds for migration
  operations. A migration request deadline can lower this timeout. Health checks
  instead use `health.timeout` to bound `PingContext` and do not use this
  statement timeout.
- `x-multi-statement`: boolean enabling multi-statement migrations.
- `x-multi-statement-max-size`: byte limit for multi-statement migrations.
  Empty or non-positive values use the upstream driver default.

Malformed boolean or integer values reject the configured database URL.

The upstream `golang-migrate` pgx driver can acquire its migration advisory lock
or inspect migration metadata while constructing or using the database driver.
Those upstream paths do not consistently expose Migrieren's request context, so
request cancellation and deadlines should not be treated as a strict bound for
every advisory-lock wait or status inspection. Migrieren relies on the upstream
driver behavior here rather than maintaining a local pgx driver fork, and can
tighten this once context-aware migrate v5 driver APIs are available.
