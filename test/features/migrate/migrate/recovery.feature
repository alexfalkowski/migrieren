@startup @migrate
Feature: Stop and recover interrupted migrations

  @clean @reset
  Scenario Outline: Fail when Postgres closes the connection
    Given I set the proxy for service 'postgres' to 'close_all'
    And I should see "postgres" as unhealthy
    When I request to migrate with <transport>:
      | database | postgres |
      | version  | 1        |
    Then I should receive an invalid migration from <transport>

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean @reset @http
  Scenario: Stop when the HTTP request times out waiting for Postgres
    Given I set the proxy for service 'postgres' to 'timeout'
    And I should see "postgres" as unhealthy
    When I request to migrate with HTTP:
      | database | postgres |
      | version  | 1        |
    Then I should receive a timed out migration from HTTP

  @clean @reset @grpc
  Scenario: Stop when the gRPC request times out waiting for Postgres
    Given I set the proxy for service 'postgres' to 'timeout'
    And I should see "postgres" as unhealthy
    When I request to migrate with gRPC:
      | database | postgres |
      | version  | 1        |
    Then I should receive a stopped deadline migration from gRPC

  @clean @grpc
  Scenario: Stop when the gRPC deadline expires during a migration
    When I request to migrate with gRPC:
      | database | timeout |
      | version  | 1       |
    Then I should receive a stopped deadline migration from gRPC
    And I should not see a completed timeout migration

  @clean @grpc
  Scenario: Stop when the gRPC client cancels a migration
    When I cancel a migration with gRPC:
      | database | timeout |
      | version  | 1       |
    Then I should receive a canceled migration from gRPC
    And I should not see a completed timeout migration

  @clean @reset
  Scenario Outline: Retry successfully after Postgres resets the connection
    Given I set the proxy for service 'postgres' to 'reset_peer'
    And I should see "postgres" as unhealthy
    When I request to migrate with <transport>:
      | database | postgres |
      | version  | 1        |
    Then I should receive an invalid migration from <transport>
    And I should receive failure diagnostics from <transport>:
      | error | invalid_config |
      | logs  | empty          |
      | stage | url            |
    And I should reset the proxy for service 'postgres'
    When I request to migrate with <transport>:
      | database | postgres |
      | version  | 1        |
    Then I should receive a successful migration from <transport>:
      | database | postgres |
      | version  | 1        |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
