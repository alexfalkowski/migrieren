# frozen_string_literal: true

When('I request configured databases with HTTP and an authorized token') do
  @response = request_databases_with_http(subject: 'service:migrieren')
end

When('I request configured databases with HTTP and no token') do
  @response = request_databases_with_http(authorization: '')
end

When('I request configured databases with HTTP and an invalid token') do
  @response = request_databases_with_http(authorization: 'Bearer not-a-real-token')
end

When('I request configured databases with HTTP as {string}') do |subject|
  @response = request_databases_with_http(subject:)
end

When('I request to apply migrations to {string} with HTTP as {string}') do |database, subject|
  @response = request_apply_with_http(database, subject:)
end

When('I request to migrate {string} to version {int} with HTTP as {string}') do |database, version, subject|
  @response = request_with_http(database, version, subject:)
end

When('I request configured databases with HTTP using an untrusted key and a privileged subject') do
  @response = request_databases_with_http(key: 'guest', subject: 'service:migrieren')
end

Then('I should receive an authorized response from HTTP') do
  expect(@response.code).to eq(200)
  expect(JSON.parse(@response.body)['databases'].length).to be > 0
end

Then('I should receive an unauthenticated response from HTTP') do
  expect(@response.code).to eq(401)
end

Then('I should receive a forbidden response from HTTP') do
  expect(@response.code).to eq(403)
end
