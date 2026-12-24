# 🔌 Migrieren API

The v1 [protobuf contract](../api/migrieren/v1/service.proto) defines the
requests and responses for both transports. The
[README quick start](../README.md#-quick-start) starts a local server on HTTP
port `11000` and gRPC port `12000`.

## 🔷 gRPC methods

The gRPC service exposes five methods.

- `migrieren.v1.Service/Migrate`
- `migrieren.v1.Service/ApplyMigrations`
- `migrieren.v1.Service/PlanMigrations`
- `migrieren.v1.Service/Status`
- `migrieren.v1.Service/ListDatabases`

## 🎯 Migrate to a target version

`migrieren.v1.Service/Migrate` runs migrations to the requested version.
To roll back, choose an earlier version greater than zero.

Request:

- `database`: logical database name from config.
- `version`: target migration version as `uint64`; must be between `1` and the server-supported signed integer maximum.

Response:

- `meta`: request metadata emitted by the service runtime.
- `migration.database`: echoed database name.
- `migration.version`: echoed target version.
- `migration.logs`: in-memory migration log lines collected during execution. Returned logs are capped at a configured maximum (`migrate.logs.max`, default 100) and start with a `migration logs truncated (showing last N of M)` marker when older lines were discarded.

Conceptual request:

```protobuf
database: "postgres"
version: 1
```

## ⏫ Apply all pending migrations

`migrieren.v1.Service/ApplyMigrations` applies all pending up migrations for a
configured database and reports the resulting migration version. If the database
is already current, the request succeeds as a no-op and reports the current
version.

Request:

- `database`: logical database name from config.

Response:

- `meta`: request metadata emitted by the service runtime.
- `migration.database`: echoed database name.
- `migration.version`: resulting migration version after applying pending
  migrations.
- `migration.logs`: in-memory migration log lines collected during execution.
  Returned logs are capped at a configured maximum (`migrate.logs.max`, default
  100) and start with a `migration logs truncated (showing last N of M)` marker
  when older lines were discarded.

Conceptual request:

```protobuf
database: "postgres"
```

> [!NOTE]
> ApplyMigrations uses the upstream `golang-migrate` v4 all-pending up path.
> Request cancellation and deadlines are honored around the migration call, but
> strict cancellation still depends on upstream context-aware driver support in
> some database paths.
>
> Migrieren intentionally does not expose step-based up/down, rollback-by-step,
> all-down, or version-zero migration APIs. Use `Migrate` when the caller knows
> the target version, or `ApplyMigrations` to converge to the latest available
> up migration.

## 🧭 Migration plan

`migrieren.v1.Service/PlanMigrations` reports current status and the migration
versions that would run for a configured database without applying migration
files. It opens the configured source to discover available migration versions,
but it does not read migration bodies, execute migrations, or expose configured
source strings, database URL strings, resolved URLs, or secret values.

Request:

- `database`: logical database name from config.
- `target_version` (optional): explicit version to preview. When omitted, the
  service preserves latest-up planning. When supplied, it must be greater than
  `0`, within the server-supported signed integer range, and present in the
  migration source.

Response:

- `meta`: request metadata emitted by the service runtime.
- `plan.status`: current migration status for the database.
- `plan.latest_version`: highest migration version available from the
  configured source, or `0` when the source has no migrations.
- `plan.target_version`: effective planned version. It equals an explicit
  request target when supplied; otherwise it is the latest source version for
  an up plan or the current status version when no up migrations can apply.
- `plan.direction`: `MIGRATION_DIRECTION_UP`, `MIGRATION_DIRECTION_DOWN`, or
  `MIGRATION_DIRECTION_NONE`.
- `plan.pending_versions`: source versions that would run in execution order.
  A down plan includes the current version and excludes the target version. For
  an omitted target on a dirty database, this preserves legacy behavior by
  listing later discovered source versions while `plan.direction` remains
  `MIGRATION_DIRECTION_NONE`; it is informational rather than executable.

Conceptual request:

```protobuf
database: "postgres"
target_version: 1
```

> [!NOTE]
> PlanMigrations is informational and does not reserve the migration source or
> database for a later request. Migrieren intentionally does not expose
> step-based up/down, rollback-by-step, all-down, or version-zero migration
> APIs. Use `Migrate` for an explicit target version and `ApplyMigrations` for
> latest. An explicit plan reports the same safe migration failure as `Migrate`
> when the current database state is dirty, its requested target is absent from
> the source, or a recorded current version is absent from the source.

## 🔎 Migration status

`migrieren.v1.Service/Status` reports the current migration state for a
configured database without applying migration files.

Request:

- `database`: logical database name from config.

Response:

- `meta`: request metadata emitted by the service runtime.
- `status.database`: echoed database name.
- `status.version`: current clean or dirty migration version. It is `0` when
  `status.state` is `MIGRATION_STATE_UNAPPLIED`, and can also be `0` with
  `MIGRATION_STATE_DIRTY` when migration metadata records a dirty recovery state
  without a version. Always use `status.state` to distinguish those cases.
- `status.state`: one of `MIGRATION_STATE_UNAPPLIED`,
  `MIGRATION_STATE_CLEAN`, or `MIGRATION_STATE_DIRTY`.

Conceptual request:

```protobuf
database: "postgres"
```

> [!NOTE]
> Status is non-migrating, but strict request cancellation depends on upstream
> `golang-migrate` v4 context support. Some database-driver inspection paths do
> not accept Migrieren's request context until the upstream project provides
> context-aware driver APIs.

Migrieren intentionally does not expose a public force-version or dirty-state
repair RPC. Dirty status means an operator must investigate the failed
migration and repair the database state outside this service before any
migration metadata is changed. A remote repair endpoint would be destructive
metadata surgery that Migrieren cannot validate generically, because the service
cannot prove the real schema or data was repaired correctly for every
application.

## 📋 Database discovery

`migrieren.v1.Service/ListDatabases` reports configured logical database names
from `migrate.databases` in config order.

Request:

- Empty request.

Response:

- `meta`: request metadata emitted by the service runtime.
- `databases[].name`: configured logical database name.

The response exposes only logical database names and request metadata.

## 🌐 HTTP façade

The HTTP RPC façade exposes the same methods.

- `POST /migrieren.v1.Service/Migrate`
- `POST /migrieren.v1.Service/ApplyMigrations`
- `POST /migrieren.v1.Service/PlanMigrations`
- `POST /migrieren.v1.Service/Status`
- `POST /migrieren.v1.Service/ListDatabases`

The examples use the `http_authorization` helper defined in the
[README quick start](../README.md#-quick-start). Run them from `test/` when
using the checked-in config. For a server without token verification and
access control, call `curl` directly and omit `--header @-`. See the
[server authentication guide](operations.md#-authentication-and-access-control)
for token audiences and access policies.

Example:

```http
POST http://localhost:11000/migrieren.v1.Service/Migrate
Content-Type: application/json
Authorization: Bearer <route-scoped-token>

{
  "database": "postgres",
  "version": 1
}
```

Copy-paste request against the local HTTP façade:

```sh
http_authorization '/migrieren.v1.Service/Migrate' |
  curl -sS -X POST http://localhost:11000/migrieren.v1.Service/Migrate \
  -H 'Content-Type: application/json' \
  --header @- \
  -d '{"database":"postgres","version":1}'
```

Copy-paste apply-all request against the local HTTP façade:

```sh
http_authorization '/migrieren.v1.Service/ApplyMigrations' |
  curl -sS -X POST http://localhost:11000/migrieren.v1.Service/ApplyMigrations \
  -H 'Content-Type: application/json' \
  --header @- \
  -d '{"database":"postgres"}'
```

Copy-paste plan request against the local HTTP façade:

```sh
http_authorization '/migrieren.v1.Service/PlanMigrations' |
  curl -sS -X POST http://localhost:11000/migrieren.v1.Service/PlanMigrations \
  -H 'Content-Type: application/json' \
  --header @- \
  -d '{"database":"postgres","target_version":1}'
```

Copy-paste status request against the local HTTP façade:

```sh
http_authorization '/migrieren.v1.Service/Status' |
  curl -sS -X POST http://localhost:11000/migrieren.v1.Service/Status \
  -H 'Content-Type: application/json' \
  --header @- \
  -d '{"database":"postgres"}'
```

Copy-paste database discovery request against the local HTTP façade:

```sh
http_authorization '/migrieren.v1.Service/ListDatabases' |
  curl -sS -X POST http://localhost:11000/migrieren.v1.Service/ListDatabases \
  -H 'Content-Type: application/json' \
  --header @- \
  -d '{}'
```

## 🚦 Error mapping

Transport behavior is intentionally simple:

- Malformed authorization header or metadata, such as an unsupported scheme:
  - gRPC: `InvalidArgument`
  - HTTP: `400`
- Missing or invalid bearer token when token verification is enabled:
  - gRPC: `Unauthenticated`
  - HTTP: `401` with `WWW-Authenticate: Bearer`
- Authenticated subject denied by the access policy:
  - gRPC: `PermissionDenied`
  - HTTP: `403`
- Migration version outside the supported range:
  - gRPC: `InvalidArgument`
  - HTTP: `400`
- Unknown database name:
  - gRPC: `NotFound`
  - HTTP: `404`
- Configuration, source, database, or migration failures:
  - gRPC: `Internal`
  - HTTP: `500`
- Request canceled by the caller:
  - gRPC: `Canceled`
  - HTTP: `499` (`Client Closed Request`, non-standard)
- Request deadline exceeded:
  - gRPC: `DeadlineExceeded`
  - HTTP: `504`

The core migrator also treats `migrate.ErrNoChange` as a successful no-op and still returns any accumulated logs.

For Migrate, ApplyMigrations, PlanMigrations, and Status requests that pass
request validation and then fail, the server adds safe failure diagnostics when
they are available. gRPC exposes them as trailers and HTTP exposes them as
response headers without changing the HTTP status code or error body shape.
This includes unknown database names, source/database setup and
reference-resolution failures, and core migration failures; invalid version
values return `InvalidArgument`/`400` before this diagnostic path runs.

- `migration-error`: one of `not_found`, `canceled`, `deadline_exceeded`,
  `invalid_config`, `invalid_migration`, or `unknown`.
- `migration-log-count`: number of migration log lines returned.
- `migration-stage`: `source` when migration-source setup or reference
  resolution failed, or `url` when database setup or database-URL reference
  resolution failed. `url` identifies the database-setup branch; it does not
  imply malformed URL syntax. Later migration or database-inspection failures
  omit this value.
- `migration-log-last`: last migration log line when logs were captured.

HTTP uses the same names as response headers:

- `Migration-Error`
- `Migration-Log-Count`
- `Migration-Stage`
- `Migration-Log-Last`
