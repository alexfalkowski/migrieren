![Gopher](assets/gopher.png)
[![CircleCI](https://circleci.com/gh/alexfalkowski/migrieren.svg?style=shield)](https://circleci.com/gh/alexfalkowski/migrieren)
[![codecov](https://codecov.io/gh/alexfalkowski/migrieren/graph/badge.svg?token=R2OD8WIKD0)](https://codecov.io/gh/alexfalkowski/migrieren)
[![Go Reference](https://pkg.go.dev/badge/github.com/alexfalkowski/migrieren/v2.svg)](https://pkg.go.dev/github.com/alexfalkowski/migrieren/v2)
[![Stability: Active](https://masterminds.github.io/stability/active.svg)](https://masterminds.github.io/stability/active.html)

# 🧭 Migrieren

Migrieren is a Go service for running Postgres schema migrations over gRPC and
HTTP. Callers can inspect migration status, preview a plan, migrate to an
explicit version, or apply all pending migrations for a configured database.
The service wraps [golang-migrate](https://github.com/golang-migrate/migrate)
and supports migration files on disk or in GitHub repositories.

The Go module is `github.com/alexfalkowski/migrieren/v2`. Go clients upgrading
from v1 must add `/v2` to their imports, including
`github.com/alexfalkowski/migrieren/v2/api/migrieren/v1`. The RPC service name
remains `migrieren.v1.Service`.

## 🚀 Quickstart

Install the Go version specified in [go.mod](go.mod), Ruby with Bundler, Docker,
and curl. The `bin` submodule uses GitHub SSH. Run the following commands from
the root of a clone named `migrieren`.

```sh
git submodule sync
git submodule update --init
make dep
make build
```

Start a disposable Postgres database. The quickstart uses ports 15432, 11000,
and 12000 on loopback and copies the two working account migrations from the
test fixtures into a temporary directory.

```sh
docker run --rm --detach --name migrieren-quickstart \
  --publish 127.0.0.1:15432:5432 \
  --env POSTGRES_DB=test --env POSTGRES_USER=test --env POSTGRES_PASSWORD=test \
  postgres:18-trixie
until docker exec migrieren-quickstart pg_isready -h 127.0.0.1 -U test -d test; do
  sleep 1
done

quickstart_dir=$(mktemp -d)
mkdir "$quickstart_dir/migrations"
cp test/migrations/000[12]_accounts.*.sql "$quickstart_dir/migrations/"
printf 'file://%s/migrations\n' "$quickstart_dir" > "$quickstart_dir/source"
cat > "$quickstart_dir/server.yaml" <<YAML
environment: development
health:
  duration: 1s
  timeout: 1s
migrate:
  databases:
    - name: postgres
      source: "file:$quickstart_dir/source"
      dsn:
        source: "pgx5://test:test@127.0.0.1:15432/test?sslmode=disable"
transport:
  http:
    address: tcp://127.0.0.1:11000
  grpc:
    address: tcp://127.0.0.1:12000
YAML
./migrieren server -config "file:$quickstart_dir/server.yaml"
```

In another terminal, call `Status` to inspect the fresh database without
applying a migration. The response includes `status.database` set to
`postgres` and `status.state` set to `1` (`MIGRATION_STATE_UNAPPLIED`).

```sh
curl --fail-with-body --silent --show-error \
  -H 'Content-Type: application/json' \
  -d '{"database":"postgres"}' \
  http://127.0.0.1:11000/migrieren.v1.Service/Status
```

Keep the server running to try the [API examples](docs/api.md#-http-examples).
When finished, press Ctrl-C in the server terminal, then run
`docker stop migrieren-quickstart` and `rm -r "$quickstart_dir"` from that terminal.

## 📚 Documentation

- [API](docs/api.md) covers HTTP and gRPC requests, migration plans, status, and errors.
- [Operations](docs/operations.md) covers configuration, source and database URLs,
  access control, health checks, and telemetry.
- [Development](docs/development.md) covers live reload, feature tests, and
  protobuf generation.
- [Protobuf contract](api/migrieren/v1/service.proto) defines the v1 service,
  requests, and responses.
