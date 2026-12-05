# 🩺 Server operations

## ⚙️ Configuration

Start the service with `./migrieren server -config file:<path>`. The
[quickstart](../README.md#-quickstart) includes a minimal local configuration.
The [feature fixture](../test/.config/server.yaml) shows the optional token,
access policy, telemetry, and limiter settings. It contains intentionally
invalid database entries for failure-path tests.

`health.duration` and `health.timeout` must be positive durations.
`health.duration` sets how often the health registrations are evaluated.
`health.timeout` bounds the online probe and each database target's source
validation and ping. Configure RPC timeouts under the HTTP and gRPC transports
and migration statement timeouts in Postgres URLs.

## 🗄️ Migration databases

`migrate.databases` requires at least one entry. Each entry has a unique
`name` used by API callers, a migration `source`, and a database connection
`dsn.source`. Both source values accept the same forms.

| Form | Resolution |
| --- | --- |
| `env:NAME` | Reads the environment variable. An unset variable fails resolution. A variable set to an empty string resolves to an empty value. |
| `file:<path>` | Reads the file contents. Relative paths are resolved from the server process working directory. |
| Literal URL | Uses the value directly, for example `pgx5://...` for a database connection. |

The supported migration source schemes are `file://` and `github://`.
The supported database scheme is `pgx5://` for Postgres. Additional
schemes require driver registration in code.

For a local migration directory, put its `file://` URL in a file or
environment variable. For example, `source: file:secrets/source` reads the
`file://migrations` URL from [`test/secrets/source`](../test/secrets/source)
when the server runs from `test/`. The `file:` prefix in a config value
always tells the resolver to read a file.

The optional `migrate.logs.max` caps the log entries in each `Migrate`
or `ApplyMigrations` response. Omit it or set it to zero for the default of
100. A positive value sets a custom cap. Negative values are invalid. When
the cap is exceeded, the service discards the oldest lines and places a
truncation marker at the start of the returned list.

## 🐙 GitHub migration sources

Use `github://[user:personal-access-token@]owner/repository[/path][#ref]`.
Without user information, the service reads the repository anonymously.
For authenticated sources the username is ignored. The optional path selects
the migration directory. The optional fragment selects a branch, tag, or commit
SHA. When omitted, it uses the repository's default branch.

The source driver lists the migration directory when it opens the repository.
Store credential-bearing URLs in a secret-backed file or environment variable.
See the [development guide](development.md#-feature-tests-and-benchmarks) for
generating the harness's ignored GitHub source file.

## 🐘 Postgres URLs

Configure Postgres connections as `pgx5://...`. Migrieren converts the scheme
for the upstream driver. Alongside standard Postgres connection settings, the
driver accepts these query parameters.

| Option | Behavior |
| --- | --- |
| `x-migrations-table` | Migration metadata table name. Omit it to use the upstream default. |
| `x-migrations-table-quoted` | Boolean. When true, include surrounding double quotes in `x-migrations-table`. |
| `x-statement-timeout` | Migration statement timeout in milliseconds. A migration request deadline can lower it. Health pings use `health.timeout`. |
| `x-multi-statement` | Boolean that enables multi-statement migrations. |
| `x-multi-statement-max-size` | Byte limit for multi-statement migrations. Empty and non-positive values select the upstream default. |

Malformed boolean or integer options reject the URL. The upstream
`golang-migrate` v4 pgx driver can acquire an advisory lock or inspect
migration metadata in paths that do not take Migrieren's request context.
An advisory-lock wait or status inspection can therefore outlast the RPC
deadline. Context-aware driver APIs upstream are needed to tighten this bound.

## 🔐 Authentication and access control

Set `transport.<http|grpc>.token` to require an
`Authorization: Bearer <token>` value for application RPCs. Supported token
kinds are `jwt`, `paseto`, and `ssh`. HTTP health and metrics routes and
the gRPC health service are exempt.

Set `transport.access` to apply a Casbin policy after token verification.
The subject is the verified token subject, the object is the
transport-scoped method, and the action is `invoke`. The token audience is
bound to the requested method.

| Transport | Token audience for `Status` | Casbin object |
| --- | --- | --- |
| HTTP | `POST /migrieren.v1.Service/Status` | `http:POST /migrieren.v1.Service/Status` |
| gRPC | `/migrieren.v1.Service/Status` | `grpc:/migrieren.v1.Service/Status` |

For JWT, `kid` selects the trusted public key and `sub` identifies the
subject used by the policy. A trusted signing key can assert any subject.
Configure public keys from issuers you trust and grant permissions in the
policy.

The [feature config](../test/.config/server.yaml) configures JWT on both
transports, and its [Casbin policy](../test/secrets/access_policy) grants
`invoke` to the `migrieren` subject. The feature harness signs tokens
with the throwaway test key and verifies both a denied `guest` subject
from that trusted key and rejection of tokens signed by an untrusted key.
See the [HTTP](../test/features/v1/transport/http/auth.feature) and
[gRPC](../test/features/v1/transport/grpc/auth.feature) scenarios.

## 💓 Health and observability

The shared runtime exposes the following probes and metrics.

| Surface | Checks observed | Operational meaning |
| --- | --- | --- |
| HTTP `GET /migrieren/livez` | `noop` | Process liveness. |
| HTTP `GET /migrieren/readyz` | `noop` | Process readiness, independent of migration dependencies. |
| HTTP `GET /migrieren/healthz` | `online` and every configured database target | Public connectivity, source validation, and database reachability. |
| gRPC health for `migrieren.v1.Service` | `noop` | Service-process health, independent of migration dependencies. |
| HTTP `GET /migrieren/metrics` | Prometheus metrics when configured | Scrape endpoint for deployments using `telemetry.metrics.kind: prometheus`. |

Use `healthz` for dependency health. It uses the shared online check's public
connectivity endpoints. For GitHub sources it validates the configured URL
without opening the remote repository. Migration requests can still encounter
GitHub reachability failures. Reserve `noop` and `online` for health checks
when naming migration databases.

The feature config enables text logging, Prometheus metrics, and OTLP tracing
to `http://localhost:4318/v1/traces`. With that config, HTTP `livez` and
`readyz` report healthy and gRPC health reports `SERVING`. HTTP `healthz`
reports unhealthy because the fixture includes invalid database targets.
