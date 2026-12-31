# frozen_string_literal: true

When('I request configured databases with gRPC') do
  @response = request_databases_with_grpc
end

Then('I should receive configured databases from gRPC:') do |table|
  expect(@response.meta.length).to be > 0
  expect(@response.databases.map(&:to_h)).to eq(table.hashes.map { |row| { name: row.fetch('database') } })
end
