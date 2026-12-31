# frozen_string_literal: true

module Migrieren
  module V1
    # Shared conversions for HTTP and gRPC migration expectations.
    module MigrationValues
      MIGRATION_STATES = {
        1 => 'unapplied',
        2 => 'clean',
        3 => 'dirty',
        'MIGRATION_STATE_UNAPPLIED' => 'unapplied',
        'MIGRATION_STATE_CLEAN' => 'clean',
        'MIGRATION_STATE_DIRTY' => 'dirty'
      }.freeze

      # Normalizes a numeric or named MigrationState enum.
      def migration_state(state)
        MIGRATION_STATES.fetch(state) { MIGRATION_STATES.fetch(state.to_s) }
      end

      MIGRATION_DIRECTIONS = {
        1 => 'none',
        2 => 'up',
        3 => 'down',
        'MIGRATION_DIRECTION_NONE' => 'none',
        'MIGRATION_DIRECTION_UP' => 'up',
        'MIGRATION_DIRECTION_DOWN' => 'down'
      }.freeze

      # Normalizes a numeric or named MigrationDirection enum.
      def migration_direction(direction)
        MIGRATION_DIRECTIONS.fetch(direction) { MIGRATION_DIRECTIONS.fetch(direction.to_s) }
      end

      # Expands the comma-separated versions or inclusive range in a plan example.
      def migration_versions(versions)
        return Range.new(*versions.split('..').map(&:to_i)).to_a if versions.include?('..')

        versions.split(',').reject(&:empty?).map(&:to_i)
      end
    end
  end
end
