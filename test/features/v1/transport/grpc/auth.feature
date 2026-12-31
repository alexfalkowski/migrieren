@startup @grpc
Feature: gRPC API authentication
  The gRPC API requires a verified token and an authorized subject.

  Scenario: Accept a request with an authorized token
    When I request configured databases with gRPC and an authorized token
    Then I should receive an authorized response from gRPC

  Scenario: Reject a request without a token
    When I request configured databases with gRPC and no token
    Then I should receive an unauthenticated response from gRPC

  Scenario: Reject a request with an invalid token
    When I request configured databases with gRPC and an invalid token
    Then I should receive an unauthenticated response from gRPC

  Scenario: Reject a request from an unauthorized subject
    When I request configured databases with gRPC as "guest"
    Then I should receive a forbidden response from gRPC

  Scenario Outline: Allow the <role> to list databases
    When I request configured databases with gRPC as "<subject>"
    Then I should receive an authorized response from gRPC

    Examples:
      | role     | subject    |
      | reader   | user:alice |
      | deployer | service:ci |

  @clean
  Scenario: Deny the reader permission to apply migrations
    When I request to apply migrations to "logs" with gRPC as "user:alice"
    Then I should receive a forbidden response from gRPC

  @clean
  Scenario: Allow the deployer to apply pending migrations
    When I request to apply migrations to "logs" with gRPC as "service:ci"
    Then I should receive a successful migration from gRPC:
      | database | logs |
      | version  | 40   |

  @clean
  Scenario: Prevent the deployer from downgrading a database
    Given the postgres database is at migration version 2 with gRPC
    When I request to migrate "postgres" to version 1 with gRPC as "service:ci"
    Then I should receive a forbidden response from gRPC

  Scenario: Reject a privileged subject signed by an untrusted key
    When I request configured databases with gRPC using an untrusted key and a privileged subject
    Then I should receive an unauthenticated response from gRPC
