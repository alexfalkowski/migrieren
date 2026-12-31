# frozen_string_literal: true

RSpec.configure do |config|
  config.wait_timeout = 3
end

RSpec::Matchers.define :have_postgres_migration do |version|
  match(notify_expectation_failures: true) do |pg|
    expect(pg.table?('schema_migrations')).to be(false)
    expect(pg.table?('migrieren_schema_migrations')).to be(true)
    expect(pg.migration_version).to eq(version)
    expect(pg.table?('accounts')).to be(true)
    expect(pg.account_count).to be > 0
    expect(pg.column?('accounts', 'update_at')).to eq(version == 2)
  end
end

RSpec::Matchers.define :have_migration_diagnostics do |rows|
  match(notify_expectation_failures: true) do |diagnostics|
    stage = rows.fetch('stage')
    log_count = diagnostics['migration-log-count'].to_i

    expect(diagnostics['migration-error']).to eq(rows.fetch('error'))
    expect(diagnostics['migration-stage']).to eq(stage.empty? ? nil : stage)

    if rows.fetch('logs') == 'present'
      expect(log_count).to be > 0
      expect(diagnostics['migration-log-last']).not_to be_empty
    else
      expect(log_count).to eq(0)
      expect(diagnostics['migration-log-last']).to be_nil
    end
  end
end
