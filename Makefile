include bin/build/make/help.mak
COVERAGE_WORKSPACE := /tmp/migrieren-reports
include bin/build/make/grpc.mak
include bin/build/make/git.mak
include bin/build/make/claude.mak
include bin/build/make/codex.mak

# Generate the local GitHub migration source from MIGRIEREN_GITHUB_TOKEN.
github-source:
	@./scripts/github-source

# Run database listing features.
features-list:
	@$(MAKE) features tags="@list"

# Run migration status features.
features-status:
	@$(MAKE) features tags="@status"

# Run migration planning features.
features-plan:
	@$(MAKE) features tags="@plan"

# Run pending migration application features.
features-apply:
	@$(MAKE) features tags="@apply"

# Run explicit-version migration features, including the GitHub source fixture.
features-migrate:
	@$(MAKE) features tags="@migrate"

# Run configuration, authentication, and observability features.
features-service:
	@$(MAKE) features tags="not (@list or @status or @plan or @apply or @migrate)"

# Run HTTP-tagged Cucumber features.
features-http:
	@$(MAKE) features tags="@http"

# Run gRPC- and configuration-tagged Cucumber features.
features-grpc:
	@$(MAKE) features tags="@grpc or @config"
