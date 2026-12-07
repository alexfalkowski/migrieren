![Gopher](assets/gopher.png)
[![CircleCI](https://circleci.com/gh/alexfalkowski/migrieren.svg?style=shield)](https://circleci.com/gh/alexfalkowski/migrieren)
[![codecov](https://codecov.io/gh/alexfalkowski/migrieren/graph/badge.svg?token=R2OD8WIKD0)](https://codecov.io/gh/alexfalkowski/migrieren)
[![Go Reference](https://pkg.go.dev/badge/github.com/alexfalkowski/migrieren/v2.svg)](https://pkg.go.dev/github.com/alexfalkowski/migrieren/v2)
[![Stability: Active](https://masterminds.github.io/stability/active.svg)](https://masterminds.github.io/stability/active.html)

# 🧭 Migrieren

Migrieren is a Go service that runs database schema migrations through a gRPC API with an HTTP RPC façade.

The Go module is `github.com/alexfalkowski/migrieren/v2`. Go clients upgrading from v1 must add `/v2` to their Migrieren imports, including `github.com/alexfalkowski/migrieren/v2/api/migrieren/v1`.

The service wraps [`golang-migrate/migrate`](https://github.com/golang-migrate/migrate) so callers can ask it to migrate a named database to a target version without embedding migration logic into every application.

## 🚀 Quick start

Install the Go version in [go.mod](go.mod), Ruby with Bundler, and `curl`.
Configure GitHub SSH access for the [`bin` submodule](.gitmodules), then run
these commands from the repository root.

```sh
git submodule sync
git submodule update --init
make dep
make build
cd test
../migrieren server -config file:.config/server.yaml
```

The [test config](test/.config/server.yaml) uses HTTP port `11000` and gRPC
port `12000`. Run the server from `test/` so its relative config and migration
paths resolve. The local readiness probe is `GET http://localhost:11000/migrieren/readyz`.

In another terminal, from the repository root, list the configured databases.
The helper uses the test signing key to produce a Bearer header for the
requested route and passes it to `curl` on standard input.

```sh
cd test
http_authorization() {
  bundle exec ruby -Ilib -rnonnative -rmigrieren \
    -e 'puts "Authorization: #{Migrieren.http_authorization(ARGV.fetch(0))}"' "$1"
}

http_authorization '/migrieren.v1.Service/ListDatabases' |
  curl -fsS http://localhost:11000/migrieren.v1.Service/ListDatabases \
    -H 'Content-Type: application/json' \
    --header @- \
    -d '{}'
```

The response includes a `databases` array with names such as `postgres`.
This request reads the configuration. To run migrations locally, set up
[Postgres for the test config](docs/development.md#-local-test-harness-expectations).

## 📚 Documentation

- [API guide](docs/api.md) covers migration, planning, status, database
  discovery, and transport errors.
- [Server configuration and health](docs/operations.md) covers database
  entries, authentication, health probes, and telemetry.
- [Migration drivers](docs/migration-drivers.md) covers file and GitHub
  sources, configuration references, and Postgres URL options.
- [Development](docs/development.md) covers live reload, tests, fixtures,
  and protobuf generation.
