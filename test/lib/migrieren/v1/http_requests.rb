# frozen_string_literal: true

module Migrieren
  module V1
    ##
    # Cucumber requests against the HTTP RPC façade on localhost:11000.
    # The client supplies the service token unless a scenario selects a subject
    # or passes an explicit Authorization header.
    module HTTPRequests
      # Calls ListDatabases. An empty authorization simulates a missing token.
      def request_databases_with_http(authorization: nil, subject: nil, key: 'migrieren')
        authorization = Migrieren.http_authorization('/migrieren.v1.Service/ListDatabases', key, subject:) if subject
        V1.server_http.list_databases(http_rpc_options(authorization))
      end

      # Calls ApplyMigrations for the named database.
      def request_apply_with_http(database, subject: nil)
        authorization = Migrieren.http_authorization('/migrieren.v1.Service/ApplyMigrations', subject:) if subject
        V1.server_http.apply_migrations(database, http_rpc_options(authorization))
      end

      # Calls Migrate and returns transport errors for timeout assertions.
      def request_with_http(database, version, subject: nil)
        authorization = Migrieren.http_authorization('/migrieren.v1.Service/Migrate', subject:) if subject
        V1.server_http.migrate(database, version, http_rpc_options(authorization))
      rescue StandardError => e
        e
      end

      # Calls PlanMigrations, preserving an omitted target version.
      def request_plan_with_http(table)
        rows = table.rows_hash
        target_version = rows['target_version'].to_i if rows.key?('target_version')
        V1.server_http.plan_migrations(rows['database'], http_rpc_options, target_version:)
      end

      # Calls Status for the named database.
      def request_status_with_http(database)
        V1.server_http.status(database, http_rpc_options)
      end

      # Restore the diagnostic names shared with gRPC trailers.
      def http_diagnostics(response)
        response.headers.transform_keys { |key| key.to_s.tr('_', '-') }
      end

      private

      def http_rpc_options(authorization = nil)
        headers = { user_agent: 'Migrieren-ruby-client/1.0 HTTP/1.0', content_type: :json, accept: :json }
        headers[:authorization] = authorization unless authorization.nil?
        Migrieren.http_options(headers:)
      end
    end
  end
end
