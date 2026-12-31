# 🩺 Server configuration and health

## ⚙️ Configuration

Pass the configuration file to `migrieren server -config file:<path>`. The
[checked-in test config](../test/.config/server.yaml) is the starting point
for the [README quick start](../README.md#-quick-start).

### 🧩 Minimal configuration shape

At minimum, you need:

- `health.duration`
- `health.timeout`
- `migrate.databases`
- `transport.http.address`
- `transport.grpc.address`

Example:

```yaml
environment: development
health:
  duration: 1s
  timeout: 1s
migrate:
  databases:
    - name: postgres
      source: file:secrets/source
      dsn:
        source: file:secrets/pg
transport:
  http:
    address: tcp://:11000
    timeout: 5s
  grpc:
    address: tcp://:12000
    timeout: 5s
```

`health.duration` sets how often the service evaluates its noop, online, and
per-database health registrations. `health.timeout` bounds the online check and
each database target's source validation and database ping. Migration request
timeouts are configured separately by the transport and database URL options.

### 🗄️ Migration database entries

`migrate.databases` must contain at least one entry. Each entry must have a
unique `name` and all of these fields:

- `name`: the logical database name used by the API request.
- `source`: how to resolve the migration source URL.
- `dsn.source`: how to resolve the database connection URL.

See [migration drivers](migration-drivers.md) for supported URLs, reference
resolution, and driver options.

`migrate.logs` is optional. `migrate.logs.max` bounds how many migration log
lines each `Migrate`/`ApplyMigrations` response returns. Omitting it or setting
it to `0` selects the default of 100; only positive values set a custom cap, and
there is no value that disables returned logs. Negative values are invalid.
When the limit is exceeded, the oldest lines are dropped and the first returned
entry is a `migration logs truncated (showing last N of M)` marker.

The test fixture reads these values from [source](../test/secrets/source)
and [pg](../test/secrets/pg). Generate the GitHub source file using the
[fixture setup](development.md#-github-migration-fixture).

```text
# test/secrets/source
file://migrations

# test/secrets/pg
pgx5://test:test@localhost:5433/test?sslmode=disable&x-migrations-table=migrieren_schema_migrations&x-statement-timeout=5000&x-multi-statement=true&x-multi-statement-max-size=2097152
```

### 🔐 Authentication and access control

To enable token verification, set `transport.http.token.kind` or
`transport.grpc.token.kind` to `jwt`, `paseto`, or `opaque`. Configure each
transport independently and supply the matching settings under its `token`
block. All Migrieren RPCs inherit their transport's default.
Send `Authorization: Bearer <token>` over HTTP or `authorization: Bearer <token>`
in gRPC metadata. Health probes and metrics remain exempt.

JWT and PASETO tokens must include the requested operation in their audience.
Use the following values for `Status` and substitute the method name for other RPCs.

| Transport | Token audience | Casbin object |
| --- | --- | --- |
| HTTP | `POST /migrieren.v1.Service/Status` | `http:POST /migrieren.v1.Service/Status` |
| gRPC | `/migrieren.v1.Service/Status` | `grpc:/migrieren.v1.Service/Status` |

Opaque tokens are scoped to the service and have no per-request audience. Each
`token.opaque` block requires its own `tokens` list, even when another kind is
the default. An empty list rejects all opaque tokens. Use the registered
subject in the access policy to restrict which methods a caller can invoke.

Configure `transport.access` with a Casbin model and policy. This enables access
checks on both transports, so configure token verification on each one you use.
Grant the verified subject the `invoke` action separately for each transport and method.
Token-protected HTTP requests return `403` without a matching grant, including
when the policy is absent. With gRPC token verification enabled, a valid token
is sufficient unless you configure `transport.access`.

The checked-in test config trusts the `migrieren` signing key on both transports. The JWT header `kid` selects the public key. Casbin checks the verified subject (`sub`), which defaults to `service:migrieren` in the feature harness.

When upgrading a go-service client to v4.10.0, update Casbin grants for clients that use the default `env.UserID`. The subject changes from `<name>` to `service:<name>`. A nonempty `SERVICE_USER_ID` overrides the entire subject. The issuer and key ID stay the same.

Each configured public key represents a trusted issuer that can assert any
subject. Configure only issuer-controlled keys and grant permissions through
the access policy.

```yaml
transport:
  access:
    model: file:secrets/access_model
    policy: file:secrets/access_policy
  http:
    address: tcp://:11000
    token:
      kind: jwt
      jwt:
        iss: migrieren
        key: migrieren
        exp: 1h
        keys:
          migrieren:
            public: file:secrets/jwt_migrieren.pub
  grpc:
    address: tcp://:12000
    token:
      kind: jwt
      jwt:
        iss: migrieren
        key: migrieren
        exp: 1h
        keys:
          migrieren:
            public: file:secrets/jwt_migrieren.pub
```

The [test policy](../test/secrets/access_policy) grants `service:migrieren` permission to invoke every method on both transports. A trusted token for `guest` passes authentication but lacks an access grant. The harness also verifies that the untrusted `guest` key cannot impersonate `service:migrieren`.

The Ruby feature harness mints matching tokens with `nonnative`
(`Migrieren.auth_token`) and attaches them automatically: an HTTP `post`
override adds a route-scoped Bearer header, and a gRPC client interceptor adds
route-scoped `authorization` metadata. See the [HTTP](../test/features/v1/transport/http/auth.feature) and
[gRPC](../test/features/v1/transport/grpc/auth.feature) authentication scenarios.

### 🧪 About the checked-in test config

`test/.config/server.yaml` intentionally contains both valid and invalid database definitions:

- `postgres` and `github` are used for successful migration scenarios.
- `timeout` is used for deadline and cancellation scenarios.
- `logs` is used for bounded migration log scenarios.
- `missing_source`, `invalid_source`, `missing_url`, `invalid_url`,
  `invalid_db`, `invalid_quoted_table`, `invalid_incomplete_quoted_table`, and
  `invalid_port` exist to exercise failure paths in feature tests.

Use a deployment-specific configuration for production. The
[development guide](development.md#-local-test-harness-expectations) describes
the services needed to run the test fixture.

## 💓 Health and observability

When running with the shared service runtime, Migrieren exposes:

- HTTP health endpoints:
  - `/migrieren/healthz`
  - `/migrieren/livez`
  - `/migrieren/readyz`
- HTTP metrics:
  - `/migrieren/metrics`
- gRPC health checks for `migrieren.v1.Service`

The probe contracts are deliberately different:

| Surface | Checks observed | Operational meaning |
| --- | --- | --- |
| HTTP `/migrieren/livez` | `noop` | Process liveness only. |
| HTTP `/migrieren/readyz` | `noop` | Process readiness only; it does not gate on migration dependencies. |
| HTTP `/migrieren/healthz` | `online` and every configured database target | Public connectivity plus source validation and database reachability. |
| gRPC health for `migrieren.v1.Service` | `noop` | Service-process health independent of migration dependencies. |

The shared `online` check uses its default public connectivity endpoints. Use
`healthz` for dependency health, not as a liveness probe that should remain
stable during an egress or database outage.

There is an important detail in the checked-in test config:

- gRPC health for `migrieren.v1.Service` reports `SERVING`.
- HTTP `/migrieren/livez` and `/migrieren/readyz` report healthy.
- HTTP `/migrieren/healthz` is expected to be unhealthy because the test config deliberately registers invalid database entries for failure-path coverage.

Health probes use internal registration names such as `noop` and `online`.
Treat those names as reserved for health wiring rather than as migration
database names.

The sample test config also enables:

- text logging,
- Prometheus metrics, and
- OTLP tracing with `http://localhost:4318/v1/traces`.

GitHub migration sources have one health-check exception: `/migrieren/healthz`
parses a configured `github://` source but does not open the remote repository
during the health check. The remote source is opened during migration
execution, so GitHub reachability failures can still appear on a migration
request after health has reported on the configured target.
