@startup @plan
Feature: Plan migrations to the latest version

  @clean
  Scenario Outline: List all pending migrations without applying them
    When I request a migration plan with <transport>:
      | database | logs |
    Then I should receive a migration plan from <transport>:
      | database         | logs      |
      | version          | 0         |
      | state            | unapplied |
      | latest_version   | 40        |
      | target_version   | 40        |
      | direction        | up        |
      | pending_versions | 1..40     |
    And I request migration status with <transport>:
      | database | logs |
    Then I should receive a migration status from <transport>:
      | database | logs      |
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

  @clean @reset
  Scenario Outline: Plan all pending migrations over a fragmented connection
    Given I set the proxy for service 'postgres' to 'slicer'
    When I request a migration plan with <transport>:
      | database | logs |
    Then I should receive a migration plan from <transport>:
      | database         | logs      |
      | version          | 0         |
      | state            | unapplied |
      | latest_version   | 40        |
      | target_version   | 40        |
      | direction        | up        |
      | pending_versions | 1..40     |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Report an empty plan when already current
    Given the logs database is at migration version 40 with <transport>
    When I request a migration plan with <transport>:
      | database | logs |
    Then I should receive a migration plan from <transport>:
      | database         | logs  |
      | version          | 40    |
      | state            | clean |
      | latest_version   | 40    |
      | target_version   | 40    |
      | direction        | none  |
      | pending_versions |       |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Report pending versions for a dirty unapplied database
    Given the postgres database has a dirty unapplied migration
    When I request a migration plan with <transport>:
      | database | postgres |
    Then I should receive a migration plan from <transport>:
      | database         | postgres |
      | version          | 0        |
      | state            | dirty    |
      | latest_version   | 3        |
      | target_version   | 0        |
      | direction        | none     |
      | pending_versions | 1,2,3    |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
