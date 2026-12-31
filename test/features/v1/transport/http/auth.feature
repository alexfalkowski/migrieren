@startup @http
Feature: HTTP API authentication
  The HTTP RPC facade requires a verified token and an authorized subject.

  Scenario: Accept a request with an authorized token
    When I request configured databases with HTTP and an authorized token
    Then I should receive an authorized response from HTTP

  Scenario: Reject a request without a token
    When I request configured databases with HTTP and no token
    Then I should receive an unauthenticated response from HTTP

  Scenario: Reject a request with an invalid token
    When I request configured databases with HTTP and an invalid token
    Then I should receive an unauthenticated response from HTTP

  Scenario: Reject a request from an unauthorized subject
    When I request configured databases with HTTP as "guest"
    Then I should receive a forbidden response from HTTP

  Scenario Outline: Allow the <role> to list databases
    When I request configured databases with HTTP as "<subject>"
    Then I should receive an authorized response from HTTP

    Examples:
      | role     | subject    |
      | reader   | user:alice |
      | deployer | service:ci |

  @clean
  Scenario: Deny the reader permission to apply migrations
    When I request to apply migrations to "logs" with HTTP as "user:alice"
    Then I should receive a forbidden response from HTTP

  @clean
  Scenario: Allow the deployer to apply pending migrations
    When I request to apply migrations to "logs" with HTTP as "service:ci"
    Then I should receive a successful migration from HTTP:
      | database | logs |
      | version  | 40   |

  @clean
  Scenario: Prevent the deployer from downgrading a database
    Given the postgres database is at migration version 2 with HTTP
    When I request to migrate "postgres" to version 1 with HTTP as "service:ci"
    Then I should receive a forbidden response from HTTP

  Scenario: Reject a privileged subject signed by an untrusted key
    When I request configured databases with HTTP using an untrusted key and a privileged subject
    Then I should receive an unauthenticated response from HTTP
