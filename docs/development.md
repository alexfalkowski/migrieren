# 🛠️ Development

Use the [README quick start](../README.md#-quick-start) to install dependencies,
build the binary, and start the server with the checked-in test config.

## 🔄 Live reload

Run `make dev` from the repository root for live reload. It uses `air` and
starts the server from `test/` with `test/.config/server.yaml`.

```sh
make dev
```

## 📋 Build and verification

Run `make help` from the repository root to see the available targets.

- `make dep` downloads and tidies Go dependencies, refreshes `vendor/`, and
  installs the Ruby gems for `test/`. Rerun it if Go reports inconsistent
  vendoring.
- `make build` builds the release binary. `make build-test` builds a test
  binary with the `features` build tag and coverage instrumentation.
- `make specs` runs Go tests with `gotestsum`, `-race`, and vendored dependencies.
- `make features` builds the test binary and runs Cucumber in `test/`. Use
  `make features-list`, `make features-status`, `make features-plan`,
  `make features-apply`, or `make features-migrate` to run an operation across
  HTTP and gRPC. Run `make features-service` for configuration, authentication,
  and observability. [CircleCI](../.circleci/config.yml) runs these same groups.
  Use `make features-http` or `make features-grpc` for transport-focused runs.
  The gRPC target also includes the configuration scenarios.
- `make benchmarks` builds the release binary and runs the benchmark-tagged
  Ruby harness.
- `make lint` checks Go, Ruby, and protobuf definitions. `make format` formats
  all three. `make -C test lint` checks the Ruby harness on its own.
- `make sec` runs `govulncheck` and the Trivy repository scan.
- `make coverage` generates HTML and function coverage reports in
  `test/reports/`.

## 🧪 Local test harness expectations

The Ruby harness under `test/` assumes:

- HTTP server on `http://localhost:11000`
- gRPC server on `localhost:12000`
- Postgres reachable by the service on `localhost:5433`
- A backing local Postgres instance on `localhost:5432` for the nonnative proxy
  and direct harness cleanup/assertion helpers

The [nonnative config](../test/nonnative.yml) defines the proxy and server
processes. For migrations against a manually started server, make Postgres
available at `localhost:5433` or change the database URL in your config.
The [test config](../test/.config/server.yaml) also points OTLP tracing at
`http://localhost:4318/v1/traces`.

If you use this repository's shared local Docker environment, start and stop it with:

```sh
make start
make stop
```

Those targets manage the shared sibling Docker checkout and may require SSH access
to that repository. If you do not use them, provide an equivalent local Postgres
database named `test` with user/password `test:test` on `localhost:5432`; the
feature harness exposes it to the service through the proxy on `localhost:5433`.

## 🐙 GitHub migration fixture

The default feature suite exercises the [GitHub source driver](migration-drivers.md#-github-migration-sources)
against a remote fixture. Run `make github-source` from the repository root
before running `make features`, `make features-migrate`, or another command
that selects the `@github` scenarios. The target reads `MIGRIEREN_GITHUB_TOKEN`
and writes the credential-bearing source URL to the ignored
`test/secrets/github` file. CircleCI runs this setup in the explicit-version
migration job.

## 🧬 Protobuf workflow

The API contract is managed with `buf`.

Generate code:

```sh
make proto-generate
```

Lint and breaking-change checks:

```sh
make proto-lint
make proto-breaking
make proto-stale
```

`make proto-stale` verifies generated protobuf outputs are current; CI runs it
after the breaking-change check.

Generation is configured in [api/buf.gen.yaml](../api/buf.gen.yaml) and currently writes:

- Go protobuf and gRPC files into `api/`
- Ruby protobuf and gRPC files into `test/lib/`

> [!CAUTION]
> Do not hand-edit generated protobuf stubs. Update [service.proto](../api/migrieren/v1/service.proto) and regenerate instead.

## 🗂️ Repository layout

- [`main.go`](../main.go) wires the CLI.
- [`internal/cmd/server.go`](../internal/cmd/server.go) registers the `server` command.
- [`internal/config/config.go`](../internal/config/config.go) composes the
  service configuration.
- [`internal/migrate/`](../internal/migrate/) runs migrations and wires drivers.
- [`internal/api/migrate/`](../internal/api/migrate/) resolves configured
  database names.
- [`internal/api/v1/migrate/`](../internal/api/v1/migrate/) defines the contract
  shared by the [gRPC](../internal/api/v1/transport/grpc/) and
  [HTTP](../internal/api/v1/transport/http/) transports.
- [`internal/health/`](../internal/health/) registers health probes and
  per-database checks.
- [`api/migrieren/v1/service.proto`](../api/migrieren/v1/service.proto) defines
  the protobuf contract.
- [`test/`](../test/) contains the Ruby harness, migrations, and local fixtures.

## 🤝 Notes for contributors

- Package documentation for Go packages belongs in `doc.go`.
- The feature harness public API is primarily the Ruby helpers under [test/lib/](../test/lib/).
