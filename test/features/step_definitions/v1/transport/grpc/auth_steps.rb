# frozen_string_literal: true

When('I request configured databases with gRPC and an authorized token') do
  @response = request_databases_with_grpc(subject: 'service:migrieren')
end

When('I request configured databases with gRPC and no token') do
  @response = request_databases_with_grpc(authorization: '')
end

When('I request configured databases with gRPC and an invalid token') do
  @response = request_databases_with_grpc(authorization: 'Bearer not-a-real-token')
end

When('I request configured databases with gRPC as {string}') do |subject|
  @response = request_databases_with_grpc(subject:)
end

When('I request to apply migrations to {string} with gRPC as {string}') do |database, subject|
  @response = request_apply_with_grpc(database, subject:)
end

When('I request to migrate {string} to version {int} with gRPC as {string}') do |database, version, subject|
  @response = request_with_grpc(database, version, subject:)
end

When('I request configured databases with gRPC using an untrusted key and a privileged subject') do
  @response = request_databases_with_grpc(key: 'guest', subject: 'service:migrieren')
end

Then('I should receive an authorized response from gRPC') do
  expect(@response.databases.length).to be > 0
end

Then('I should receive an unauthenticated response from gRPC') do
  expect(@response).to be_a(GRPC::Unauthenticated)
end

Then('I should receive a forbidden response from gRPC') do
  expect(@response).to be_a(GRPC::PermissionDenied)
end
