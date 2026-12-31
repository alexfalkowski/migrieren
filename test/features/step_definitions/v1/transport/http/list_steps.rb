# frozen_string_literal: true

When('I request configured databases with HTTP') do
  @response = request_databases_with_http
end

Then('I should receive configured databases from HTTP:') do |table|
  expect(@response.code).to eq(200)

  resp = JSON.parse(@response.body)

  expect(resp['meta'].length).to be > 0
  expect(resp['databases']).to eq(table.hashes.map { |row| { 'name' => row.fetch('database') } })
end
