# frozen_string_literal: true

Then('I should receive a not found migration from gRPC') do
  expect(@response).to be_a(GRPC::NotFound)
end

Then('I should receive an invalid migration from gRPC') do
  expect(@response).to be_a(GRPC::Internal)
end

Then('I should receive failure diagnostics from gRPC:') do |table|
  expect(grpc_diagnostics(@response)).to have_migration_diagnostics(table.rows_hash)
end
