# frozen_string_literal: true

Given('the {word} database is at migration version {int} with HTTP') do |database, version|
  response = request_with_http(database, version)

  expect(response.code).to eq(200)
  expect(JSON.parse(response.body).fetch('migration').fetch('version')).to eq(version)
end

When('I request to migrate with HTTP:') do |table|
  rows = table.rows_hash
  @response = request_with_http(rows['database'], rows['version'].to_i)
end

Then('I should receive a successful migration from HTTP:') do |table|
  expect(@response.code).to eq(200)

  resp = JSON.parse(@response.body)
  migration = resp['migration']
  rows = table.rows_hash
  logs = migration['logs'] || []

  expect(resp['meta'].length).to be > 0
  expect(migration['database']).to eq(rows['database'])
  expect(migration['version']).to eq(rows['version'].to_i)
  expect(logs.length).to be >= 0

  expect_postgres_migration(rows['version'].to_i) if rows['database'] == 'postgres'
  expect_log_migration(rows['version'].to_i) if rows['database'] == 'logs'
end

Then('I should receive an invalid argument migration from HTTP') do
  expect(@response.code).to eq(400)
end

Then('I should receive a timed out migration from HTTP') do
  expect(@response).to be_a(Timeout::Error).or(
    have_attributes(cause: be_a(Net::ReadTimeout))
  )
end

def request_with_http(database, version)
  opts = Migrieren.http_options(
    headers: {
      user_agent: 'Migrieren-ruby-client/1.0 HTTP/1.0',
      content_type: :json, accept: :json
    }
  )

  Migrieren::V1.server_http.migrate(database, version, opts)
rescue StandardError => e
  e
end
