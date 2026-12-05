# 🔌 Migrieren API

Migrieren exposes `migrieren.v1.Service` over gRPC and maps each full gRPC
method name to an HTTP `POST` route. See the [protobuf contract](../api/migrieren/v1/service.proto)
for fields and wire types and the [operations guide](operations.md#-authentication-and-access-control)
for access control.

| RPC | Purpose |
| --- | --- |
| `ListDatabases` | Lists configured database names in config order. |
| `Status` | Reports the current migration version and state for a database. |
| `PlanMigrations` | Previews versions that would run for a database. |
| `Migrate` | Migrates a database up or down to an explicit version. |
| `ApplyMigrations` | Applies all pending up migrations for a database. |

## 🗄️ Database discovery

`ListDatabases` accepts an empty request. The response contains request
metadata and `databases[].name` in configuration order. The server keeps
source URLs, database URLs, and credentials out of the response. RPCs that act
on a database take a logical name from this list.

## 🔎 Migration status

`Status` reports the current migration version and state without applying a
migration. Read `status.state` to distinguish `MIGRATION_STATE_UNAPPLIED`,
`MIGRATION_STATE_CLEAN`, and `MIGRATION_STATE_DIRTY`. The version is zero
for an unapplied database and can also be zero when dirty migration metadata
records a recovery state without a version.

If a database is dirty, investigate the failed migration and repair the schema
or data outside Migrieren before changing migration metadata. The service
cannot verify that the underlying schema or data is correct, so dirty-state
repair and forced version changes are operator actions performed outside the
API.

## 🧭 Migration plans

`PlanMigrations` reports current status, the latest version available in the
source, an effective target version, the direction, and the pending versions
in execution order. It opens the source to discover versions without reading
migration bodies or executing migrations. The plan omits configured and
resolved source and database URLs.

- Omit `target_version` to preview pending up migrations. The effective target
  is the latest source version when up migrations can run, or the current
  version otherwise. An empty source reports a latest version of zero.
- Supply a positive `target_version` within the server's signed integer range
  to preview a specific target. A down plan includes the current version and
  excludes the target version.
- An explicit plan returns the same failure as `Migrate` when the database is
  dirty or the requested target or recorded current version is absent from the
  source. With an omitted target on a dirty database, the plan can list later
  source versions while reporting `MIGRATION_DIRECTION_NONE`. These versions
  are informational.

A plan is a point-in-time preview. It reserves neither the source nor the
database for subsequent execution.

## ⏫ Migration execution

Use `Migrate` for a known target version, including rollback to a lower
version. The requested version must be positive and fit within the server's
signed integer range. Use `ApplyMigrations` to converge to the latest
available up migration. An already-current database is a successful no-op.

Both calls return the database name, version, and captured logs.
`Migrate` echoes the target version, while `ApplyMigrations` reports the
resulting version. When older log lines are discarded, the response begins
with a `migration logs truncated (showing last N of M)` marker. See
[migration configuration](operations.md#%EF%B8%8F-migration-databases) for the cap and
[Postgres URLs](operations.md#-postgres-urls) for the limits of request deadlines
in driver setup and inspection.

## 🌐 HTTP examples

With the [quickstart](../README.md#-quickstart) running, send JSON to the HTTP
listener on port 11000. Run these requests in order on the disposable database
to discover its name, inspect its state, preview version 1, migrate to version
1, and apply the remaining migration to reach version 2.

```sh
http_rpc() {
  curl --fail-with-body --silent --show-error \
    -H 'Content-Type: application/json' \
    -d "$2" "http://127.0.0.1:11000/migrieren.v1.Service/$1"
}

http_rpc ListDatabases '{}'
http_rpc Status '{"database":"postgres"}'
http_rpc PlanMigrations '{"database":"postgres","target_version":1}'
http_rpc Migrate '{"database":"postgres","version":1}'
http_rpc ApplyMigrations '{"database":"postgres"}'
```

### 🔐 Requests against the feature configuration

The [feature configuration](../test/.config/server.yaml) requires a
route-scoped Bearer token for application RPCs. With that server running and
after `make dep`, run this example from `test/`. The helper uses the
throwaway test signing key and passes the generated header through stdin.

```sh
http_authorization() {
  bundle exec ruby -Ilib -rnonnative -rmigrieren \
    -e 'puts "Authorization: #{Migrieren.http_authorization(ARGV.fetch(0))}"' "$1"
}

http_authorization '/migrieren.v1.Service/Status' |
  curl --fail-with-body --silent --show-error \
    -H 'Content-Type: application/json' --header @- \
    -d '{"database":"postgres"}' \
    http://127.0.0.1:11000/migrieren.v1.Service/Status
```

## 📡 gRPC examples

With [Buf](https://buf.build/docs/cli/) and a fresh quickstart database, run
the same sequence from the repository root against the plaintext gRPC listener
on port 12000. Protobuf JSON uses `targetVersion` and represents 64-bit
integers as strings.

```sh
grpc_rpc() {
  buf curl --protocol grpc --schema api --data "$2" \
    "http://127.0.0.1:12000/migrieren.v1.Service/$1"
}

grpc_rpc ListDatabases '{}'
grpc_rpc Status '{"database":"postgres"}'
grpc_rpc PlanMigrations '{"database":"postgres","targetVersion":"1"}'
grpc_rpc Migrate '{"database":"postgres","version":"1"}'
grpc_rpc ApplyMigrations '{"database":"postgres"}'
```

## 🚦 Errors and diagnostics

| Condition | gRPC | HTTP |
| --- | --- | --- |
| Missing or invalid credentials when verification is enabled | `Unauthenticated` | 401 |
| Authenticated subject denied by the access policy | `PermissionDenied` | 403 |
| Migration version outside the supported range | `InvalidArgument` | 400 |
| Unknown database name | `NotFound` | 404 |
| Configuration, source, database, or migration failure | `Internal` | 500 |
| Request canceled by the caller | `Canceled` | 499 (non-standard) |
| Request deadline exceeded | `DeadlineExceeded` | 504 |

After request validation, failed `Migrate`, `ApplyMigrations`,
`PlanMigrations`, and `Status` calls include diagnostics when available.
gRPC returns trailing metadata. HTTP returns response headers and keeps the
usual status and error body. A version outside the supported range fails
during validation, before these diagnostics are attached.

| gRPC trailer / HTTP header | Value |
| --- | --- |
| `migration-error` / `Migration-Error` | `not_found`, `canceled`, `deadline_exceeded`, `invalid_config`, `invalid_migration`, or `unknown`. |
| `migration-stage` / `Migration-Stage` | `source` for source setup or reference resolution, or `url` for database setup or reference resolution, including failures beyond URL syntax. Later migration or inspection failures omit this value. |
| `migration-log-count` / `Migration-Log-Count` | Count of returned migration log lines. |
| `migration-log-last` / `Migration-Log-Last` | Last migration log line, when logs were captured. |
