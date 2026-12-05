# 🛠️ Development

Use the [quickstart](../README.md#-quickstart) to initialize the submodule,
install dependencies, and build the binary. Run `make help` in the repository
root for available targets. If Go reports inconsistent vendoring, run
`make dep` to refresh the vendored modules and install the test gems.

## ♻️ Live reload

`make dev` uses [Air](https://github.com/air-verse/air) to rebuild and restart
the service. It runs the [feature config](../test/.config/server.yaml) from
`test/` so that relative references resolve against its fixtures.

To use the same config without live reload, run the following from the
repository root after building.

```sh
cd test
../migrieren server -config file:.config/server.yaml
```

This config expects Postgres on `localhost:5433` and an OTLP collector at
`http://localhost:4318/v1/traces`. The feature harness starts the Postgres
proxy. For a standalone run, use the quickstart or provide dependencies at the
addresses in a config of your own. The fixture requires
[authenticated API requests](api.md#-requests-against-the-feature-configuration).

## 🧪 Feature tests and benchmarks

The Ruby/Cucumber harness manages Migrieren on HTTP port 11000 and gRPC port
12000. It starts a fault-injection proxy on port 5433 that forwards to Postgres
on port 5432. Provide a local Postgres database and user named `test` with
password `test` on port 5432. The harness also connects directly to this
database for cleanup and assertions. See the
[nonnative wiring](../test/nonnative.yml) and [test DSN](../test/secrets/pg).

The repository's shared Docker environment can provide the backing services.
Start it with `make start` and stop it with `make stop`. These targets
manage the shared sibling Docker checkout and may need GitHub SSH access.

With `MIGRIEREN_GITHUB_TOKEN` set to a token for the remote migration fixture,
run the following from the repository root. `make github-source` writes the
credential-bearing URL to the ignored `test/secrets/github` file.

```sh
make github-source
make features
```

Use `make features-http` or `make features-grpc` for the transport-specific
CI suites. The gRPC target also includes configuration scenarios.
`make benchmarks` builds the release binary and runs the benchmark-tagged
Ruby harness. `make coverage` generates HTML and function coverage reports
under `test/reports/`.

## ✅ Local checks

- `make specs` runs the Go tests with gotestsum, the race detector, and vendored dependencies.
- `make lint` checks Go, Ruby, and protobuf. Use `make format` to format all three.
- `make sec` runs govulncheck and a Trivy repository scan.

[CircleCI configuration](../.circleci/config.yml)

## 🧬 Protobuf workflow

After editing the [service definition](../api/migrieren/v1/service.proto),
regenerate the stubs, lint the schema, and check compatibility with `master`.

```sh
make proto-generate
make proto-lint
make proto-breaking
```

[Buf generation](../api/buf.gen.yaml) writes Go stubs into `api/` and Ruby
stubs into `test/lib/`. Review and commit the generated changes with the schema.
To repeat CI's check, run `make proto-stale` from a clean checkout. It
regenerates the stubs and fails if any tracked file has an unstaged change.

## 🗂️ Code and test entry points

- [Server command](../internal/cmd/server.go) starts the runtime.
  [Config composition](../internal/config/config.go) defines its settings.
- [Migration engine](../internal/migrate) wires the drivers.
  [API adapter](../internal/api/migrate) resolves configured database names.
- [Versioned API](../internal/api/v1/migrate) is shared by the
  [HTTP](../internal/api/v1/transport/http) and
  [gRPC](../internal/api/v1/transport/grpc) handlers.
- [Feature scenarios](../test/features) use the [Ruby harness helpers](../test/lib).

Put Go package documentation in `doc.go` and follow the repository's
[contributor guidance](../AGENTS.md).
