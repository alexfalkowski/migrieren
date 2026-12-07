include bin/build/make/help.mak
COVERAGE_WORKSPACE := /tmp/migrieren-reports
include bin/build/make/grpc.mak
include bin/build/make/git.mak
include bin/build/make/claude.mak
include bin/build/make/codex.mak

# Generate the local GitHub migration source from MIGRIEREN_GITHUB_TOKEN.
github-source:
	@./scripts/github-source

# Run HTTP-tagged Cucumber features.
features-http:
	@$(MAKE) features tags="@http"

# Run gRPC- and configuration-tagged Cucumber features.
features-grpc:
	@$(MAKE) features tags="@grpc or @config"
