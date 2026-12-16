@startup @plan
Feature: Plan migrations to an explicit version

  @clean
  Scenario Outline: Plan version <target_version> from version <current_version> without applying migrations
    Given the postgres database is at migration version <current_version> with <transport>
    When I request a migration plan with <transport>:
      | database       | postgres         |
      | target_version | <target_version> |
    Then I should receive a migration plan from <transport>:
      | database         | postgres           |
      | version          | <current_version>  |
      | state            | clean              |
      | latest_version   | 3                  |
      | target_version   | <target_version>   |
      | direction        | <direction>        |
      | pending_versions | <pending_versions> |
    And I request migration status with <transport>:
      | database | postgres |
    Then I should receive a migration status from <transport>:
      | database | postgres          |
      | version  | <current_version> |
      | state    | clean             |

    @http
    Examples: HTTP
      | transport | current_version | target_version | direction | pending_versions |
      | HTTP      | 1               | 1              | none      |                  |
      | HTTP      | 1               | 2              | up        | 2                |
      | HTTP      | 2               | 1              | down      | 2                |

    @grpc
    Examples: gRPC
      | transport | current_version | target_version | direction | pending_versions |
      | gRPC      | 1               | 1              | none      |                  |
      | gRPC      | 1               | 2              | up        | 2                |
      | gRPC      | 2               | 1              | down      | 2                |

  @clean
  Scenario Outline: Plan an explicit target from an unapplied database
    When I request a migration plan with <transport>:
      | database       | postgres |
      | target_version | 2        |
    Then I should receive a migration plan from <transport>:
      | database         | postgres  |
      | version          | 0         |
      | state            | unapplied |
      | latest_version   | 3         |
      | target_version   | 2         |
      | direction        | up        |
      | pending_versions | 1,2       |
    And I request migration status with <transport>:
      | database | postgres |
    Then I should receive a migration status from <transport>:
      | database | postgres  |
      | version  | 0         |
      | state    | unapplied |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
