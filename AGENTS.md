# AGENTS.md

Migrieren is a Go service that runs database migrations through gRPC and an
HTTP RPC façade. Its feature-test harness uses Ruby and Cucumber.

## Shared guidance

Follow [bin/AGENTS.md](bin/AGENTS.md) for shared skills and downstream defaults.
Migrieren's decisions are indexed in [Accepted design](docs/agents/accepted-design.md).

## Development and verification

Use `make help` to discover targets and the [CircleCI config](.circleci/config.yml)
for CI job definitions. See the [shared project workflow](bin/skills/project-workflow/references/downstream-defaults.md)
for submodule bootstrap and Make conventions. If Go reports inconsistent
vendoring or you change Go dependencies, run `make dep`. It refreshes
`vendor/` and installs the Ruby gems under `test/`.

The [quick start](README.md#-quick-start) covers startup with the checked-in
config. The [development guide](docs/development.md) covers local test setup.
`make features` builds with the `features` tag used by
[main_test.go](main_test.go). Use the [operation and service feature targets](docs/development.md#-build-and-verification)
to match the CircleCI feature groups. Use `make -C test lint` for feature-harness
Ruby linting.

## Service and driver contracts

- [main.go](main.go) wires the CLI. [internal/cmd](internal/cmd) registers
  `server` and composes configuration, health, and the versioned API.
  [The v1 module](internal/api/v1/module.go) wires both transports.
  [Shared Go composition conventions](bin/skills/go-standards/references/conventions.md#user-facing-apis)
- [internal/api/migrate](internal/api/migrate) resolves configured database
  names. [internal/api/v1/migrate](internal/api/v1/migrate) defines the contract
  shared by the [gRPC](internal/api/v1/transport/grpc) and
  [HTTP RPC](internal/api/v1/transport/http) transports. Migration failures
  attach request metadata via `meta.WithAttributes`.
  [Transport error mapping](docs/api.md#-error-mapping)
- [internal/migrate](internal/migrate) runs migrations through
  `golang-migrate/v4` and captures migration output in its
  [in-memory logger](internal/migrate/telemetry/logger/logger.go).
  The [source drivers](internal/migrate/source/source.go) support `file://`
  and `github://`. The [database driver](internal/migrate/database/database.go)
  accepts `pgx5://` and rewrites it to `postgres://` internally. Health pings
  use a telemetry-instrumented database handle.
- [Service configuration](internal/config/config.go) embeds go-service config
  and adds health and migration sections. The migration `source` and
  `dsn.source` resolve through the go-service filesystem, for example
  `file:secrets/pg`.
- [internal/health](internal/health) registers per-database checks through
  go-health. The [test config](test/.config/server.yaml) deliberately includes
  invalid targets for failure-path coverage.

## Protobuf and feature harness

- Update [service.proto](api/migrieren/v1/service.proto) for contract or
  protobuf comment changes and run `make proto-generate`.
  [Buf generation](api/buf.gen.yaml) writes source-relative Go stubs under
  `api/` and Ruby stubs under `test/lib/`.
- [Ruby client helpers](test/lib/migrieren.rb) connect to HTTP on
  `localhost:11000` and gRPC on `localhost:12000`.
  [Nonnative](test/nonnative.yml) starts the server and proxies Postgres
  from `localhost:5433` to the backing database on `localhost:5432`.
  The default [feature suite](test/features) includes the remote GitHub
  migration fixture. [Fixture setup](docs/development.md#-github-migration-fixture)
- Follow the shared Go and Ruby documentation conventions. The feature
  harness's supported helper API lives in [test/lib](test/lib). Describe
  route mappings and required local services in its RDoc when callers need
  that information.
  [Go](bin/skills/go-standards/references/conventions.md#documentation) ·
  [Ruby](bin/skills/ruby-standards/references/conventions.md#documentation) ·
  [Documentation standards](bin/skills/doc-standards/SKILL.md)
