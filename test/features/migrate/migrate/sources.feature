@startup @migrate
Feature: Migrate from a GitHub source

  @clean @github
  Scenario Outline: Apply GitHub migrations through version <version>
    When I request to migrate with <transport>:
      | database | github    |
      | version  | <version> |
    Then I should receive a successful migration from <transport>:
      | database | github    |
      | version  | <version> |
    And I request migration status with <transport>:
      | database | github |
    Then I should receive a migration status from <transport>:
      | database | github    |
      | version  | <version> |
      | state    | clean     |

    @http
    Examples: HTTP
      | transport | version |
      | HTTP      | 1       |
      | HTTP      | 2       |

    @grpc
    Examples: gRPC
      | transport | version |
      | gRPC      | 1       |
      | gRPC      | 2       |
