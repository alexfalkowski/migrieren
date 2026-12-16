@startup @status
Feature: Report migration status failures

  Scenario Outline: Report an unknown database
    When I request migration status with <transport>:
      | database | missing |
    Then I should receive a not found migration from <transport>

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  Scenario Outline: Report invalid connection configuration for <database>
    When I request migration status with <transport>:
      | database | <database> |
    Then I should receive an invalid migration from <transport>
    And I should receive failure diagnostics from <transport>:
      | error | <error> |
      | logs  | <logs>  |
      | stage | <stage> |

    @http
    Examples: HTTP
      | transport | database    | error          | logs  | stage |
      | HTTP      | missing_url | invalid_config | empty | url   |
      | HTTP      | invalid_url | invalid_config | empty | url   |

    @grpc
    Examples: gRPC
      | transport | database    | error          | logs  | stage |
      | gRPC      | missing_url | invalid_config | empty | url   |
      | gRPC      | invalid_url | invalid_config | empty | url   |

  @reset
  Scenario Outline: Reject <fault> Postgres responses
    Given I set the proxy for service 'postgres' to '<fault>'
    When I request migration status with <transport>:
      | database | postgres |
    Then I should receive an invalid migration from <transport>

    @http
    Examples: HTTP
      | transport | fault        |
      | HTTP      | invalid_data |
      | HTTP      | limit_data   |

    @grpc
    Examples: gRPC
      | transport | fault        |
      | gRPC      | invalid_data |
      | gRPC      | limit_data   |
