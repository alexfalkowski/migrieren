# Accepted design for the project workflow

Part of the [accepted-design index](../accepted-design.md).

## Feature testing and the GitHub fixture

Ruby/Cucumber is Migrieren's primary automated coverage for service behavior.
[Shared testing standards](../../../bin/skills/testing-standards/SKILL.md)

The regular HTTP and gRPC feature scenarios exercise the `github://` source
driver against the shared remote fixture. Keep that coverage in the default
`make features` gate. Raise concrete fixture failures, missing credentials, or
upstream behavior changes when there is current evidence.

[Feature suite](../../../test/features) ·
[Feature configuration](../../../test/.config/server.yaml) ·
[GitHub source setup](../../../scripts/github-source)

## CI coverage

CircleCI runs a feature job for each migration operation and one for
configuration, authentication, and observability. Each job runs the group's
Make target and stages raw Go coverage profiles in its own workspace partition.
After all feature groups and the benchmark job succeed, the coverage job
restores those profiles, runs `make coverage`, and sends the merged report to
Codecov.

Benchmarks run against the release binary, which has no coverage
instrumentation. Each feature and benchmark job stores its own test reports.

[CircleCI coverage workflow](../../../.circleci/config.yml) ·
[Shared coverage workspace targets](../../../bin/README.md#-stage-partitioned-go-coverage-in-ci)

## CI auxiliary services

CircleCI runs the OpenTelemetry Collector alongside PostgreSQL in feature
and benchmark jobs. It accepts OTLP traces on port 4318 and discards them.

[CircleCI configuration](../../../.circleci/config.yml)

## Docker publication

The architecture-specific jobs build and push images before the manifest job
publishes the multi-architecture manifest. The workflow allows automatic
reruns. Raise a reliability finding when there is evidence of a current
failure mode such as tag drift, an unscanned published digest, harmful rerun
side effects, or a rollback or reproducibility incident.

[CircleCI release workflow](../../../.circleci/config.yml)

## Dependency changes

The repository's Make targets own dependency updates. The shared review PR
workflow captures the resulting dependency files in the review commit. Raise a
reliability finding when there is evidence of drift that this workflow failed
to capture.

[Repository Makefile](../../../Makefile) ·
[Shared review PR workflow](../../../bin/skills/review-pr/SKILL.md)
