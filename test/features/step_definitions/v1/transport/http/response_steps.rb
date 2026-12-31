# frozen_string_literal: true

Then('I should receive a not found migration from HTTP') do
  expect(@response.code).to eq(404)
end

Then('I should receive an invalid migration from HTTP') do
  expect(@response.code).to eq(500)
end

Then('I should receive failure diagnostics from HTTP:') do |table|
  expect(http_diagnostics(@response)).to have_migration_diagnostics(table.rows_hash)
end
