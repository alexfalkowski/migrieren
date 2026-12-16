# frozen_string_literal: true

Given('the {word} database is at migration version {int} with gRPC') do |database, version|
  response = request_with_grpc(database, version)

  expect(response).to be_a(Migrieren::V1::MigrateResponse)
  expect(response.migration.version).to eq(version)
end

When('I request to migrate with gRPC:') do |table|
  rows = table.rows_hash
  @response = request_with_grpc(rows['database'], rows['version'].to_i)
end

When('I cancel a migration with gRPC:') do |table|
  @response = cancel_with_grpc(table)
end

Then('I should receive a successful migration from gRPC:') do |table|
  rows = table.rows_hash

  expect(@response.meta.length).to be > 0
  expect(@response.migration.database).to eq(rows['database'])
  expect(@response.migration.version).to eq(rows['version'].to_i)
  expect(@response.migration.logs.length).to be >= 0

  expect_postgres_migration(rows['version'].to_i) if rows['database'] == 'postgres'
  expect_log_migration(rows['version'].to_i) if rows['database'] == 'logs'
end

Then('I should receive an invalid argument migration from gRPC') do
  expect(@response).to be_a(GRPC::InvalidArgument)
end

Then('I should receive a stopped deadline migration from gRPC') do
  expect(@response).to be_a(GRPC::DeadlineExceeded).or be_a(GRPC::Cancelled)
end

Then('I should receive a canceled migration from gRPC') do
  expect(@response).to be_a(GRPC::Cancelled)
end

def request_with_grpc(database, version)
  deadline = Time.now + 1 if database == 'timeout'
  request = Migrieren::V1::MigrateRequest.new(database:, version:)

  Migrieren::V1.server_grpc.migrate(request, Migrieren.grpc_options(deadline:))
rescue StandardError => e
  e
end

def cancel_with_grpc(table)
  rows = table.rows_hash
  request = Migrieren::V1::MigrateRequest.new(database: rows['database'], version: rows['version'].to_i)
  operation = grpc_migrate_operation(request)
  thread = execute_grpc_operation(operation)

  sleep 0.2
  operation.cancel
  thread.value
end

def grpc_migrate_operation(request)
  Migrieren::V1.server_grpc.request_response(
    '/migrieren.v1.Service/Migrate',
    request,
    Migrieren::V1::MigrateRequest.method(:encode),
    Migrieren::V1::MigrateResponse.method(:decode),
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
