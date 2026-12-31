# frozen_string_literal: true

module Migrieren
  module V1
    ##
    # Cucumber requests against migrieren.v1.Service on localhost:12000.
    # Return RPC failures to the step so it can check the status and trailers.
    module GRPCRequests
      # Calls ListDatabases. An empty authorization simulates a missing token.
      def request_databases_with_grpc(authorization: nil, subject: nil, key: 'migrieren')
        authorization = Migrieren.grpc_authorization('/migrieren.v1.Service/ListDatabases', key, subject:) if subject
        request = ListDatabasesRequest.new
        V1.server_grpc.list_databases(request, grpc_request_options(authorization))
      rescue StandardError => e
        e
      end

      # Calls ApplyMigrations for the named database.
      def request_apply_with_grpc(database, subject: nil)
        authorization = Migrieren.grpc_authorization('/migrieren.v1.Service/ApplyMigrations', subject:) if subject
        request = ApplyMigrationsRequest.new(database:)
        V1.server_grpc.apply_migrations(request, grpc_request_options(authorization))
      rescue StandardError => e
        e
      end

      # Calls Migrate with a one-second deadline for the timeout fixture.
      def request_with_grpc(database, version, subject: nil)
        authorization = Migrieren.grpc_authorization('/migrieren.v1.Service/Migrate', subject:) if subject
        deadline = Time.now + 1 if database == 'timeout'
        request = MigrateRequest.new(database:, version:)
        V1.server_grpc.migrate(request, grpc_request_options(authorization, deadline:))
      rescue StandardError => e
        e
      end

      # Calls PlanMigrations, preserving an omitted target version.
      def request_plan_with_grpc(table)
        rows = table.rows_hash
        attrs = { database: rows['database'] }
        attrs[:target_version] = rows['target_version'].to_i if rows.key?('target_version')
        request = PlanMigrationsRequest.new(**attrs)
        V1.server_grpc.plan_migrations(request, Migrieren.grpc_options)
      rescue StandardError => e
        e
      end

      # Calls Status for the named database.
      def request_status_with_grpc(database)
        request = StatusRequest.new(database:)
        V1.server_grpc.status(request, Migrieren.grpc_options)
      rescue StandardError => e
        e
      end

      # Use the first value when a diagnostic trailer occurs more than once.
      def grpc_diagnostics(response)
        response.metadata.transform_values { |value| value.is_a?(Array) ? value.first : value }
      end

      # Cancels an in-flight Migrate call and waits for its result.
      def cancel_with_grpc(table)
        rows = table.rows_hash
        request = MigrateRequest.new(database: rows['database'], version: rows['version'].to_i)
        operation = grpc_migrate_operation(request)
        thread = execute_grpc_operation(operation)

        sleep 0.2
        operation.cancel
        thread.value
      end

      private

      def grpc_request_options(authorization, deadline: nil)
        metadata = authorization.nil? ? {} : { 'authorization' => authorization }
        Migrieren.grpc_options(metadata:, deadline:)
      end

      def grpc_migrate_operation(request)
        V1.server_grpc.request_response(
          '/migrieren.v1.Service/Migrate',
          request,
          MigrateRequest.method(:encode),
          MigrateResponse.method(:decode),
          **Migrieren.grpc_options,
          return_op: true
        )
      end

      def execute_grpc_operation(operation)
        Thread.new do
          operation.execute
        rescue StandardError => e
          e
        end
      end
    end
  end
end
