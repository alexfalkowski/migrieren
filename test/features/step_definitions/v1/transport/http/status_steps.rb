# frozen_string_literal: true

When('I request migration status with HTTP:') do |table|
  @response = request_status_with_http(table.rows_hash.fetch('database'))
end

Then('I should receive a migration status from HTTP:') do |table|
  expect(@response.code).to eq(200)

  resp = JSON.parse(@response.body)
  status = resp['status']
  rows = table.rows_hash

  expect(resp['meta'].length).to be > 0
  expect(status['database']).to eq(rows['database'])
  expect(status.fetch('version', 0)).to eq(rows['version'].to_i)
  expect(migration_state(status['state'])).to eq(rows['state'])
end
