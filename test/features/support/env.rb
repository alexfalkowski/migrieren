# frozen_string_literal: true

lib = File.expand_path('../../lib', __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)

require 'nonnative'
require 'migrieren'

require 'migrieren/v1/grpc_requests'
require 'migrieren/v1/http_requests'
require 'migrieren/v1/migration_values'

World(Migrieren::V1::GRPCRequests, Migrieren::V1::HTTPRequests, Migrieren::V1::MigrationValues)
