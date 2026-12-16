@startup @plan
Feature: Report migration planning failures

  @clean
  Scenario Outline: Reject <case> plan target version
    When I request a migration plan with <transport>:
      | database       | postgres         |
      | target_version | <target_version> |
    Then I should receive an invalid argument migration from <transport>

    @http
    Examples: HTTP
      | transport | case      | target_version      |
      | HTTP      | zero      | 0                   |
      | HTTP      | oversized | 9223372036854775808 |

    @grpc
    Examples: gRPC
      | transport | case      | target_version      |
      | gRPC      | zero      | 0                   |
      | gRPC      | oversized | 9223372036854775808 |

  @clean
  Scenario Outline: Reject a plan target that is not in the migration source
    When I request a migration plan with <transport>:
      | database       | postgres |
      | target_version | 4        |
    Then I should receive an invalid migration from <transport>
    And I should receive failure diagnostics from <transport>:
      | error | invalid_migration |
      | logs  | empty             |
      | stage |                   |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Reject an explicit target from a dirty migration state
    Given I request to migrate with <transport>:
      | database | postgres |
      | version  | 3        |
    And I should receive an invalid migration from <transport>
    When I request a migration plan with <transport>:
      | database       | postgres |
      | target_version | 1        |
    Then I should receive an invalid migration from <transport>
    When I request migration status with <transport>:
      | database | postgres |
    Then I should receive a migration status from <transport>:
      | database | postgres |
      | version  | 3        |
      | state    | dirty    |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  Scenario Outline: Report an unknown database
    When I request a migration plan with <transport>:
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

  @clean
  Scenario Outline: Report invalid migration configuration for <database>
    When I request a migration plan with <transport>:
      | database | <database> |
    Then I should receive an invalid migration from <transport>
    And I should receive failure diagnostics from <transport>:
      | error | <error> |
      | logs  | <logs>  |
      | stage | <stage> |

    @http
    Examples: HTTP
      | transport | database       | error          | logs  | stage  |
      | HTTP      | missing_source | invalid_config | empty | source |
      | HTTP      | missing_url    | invalid_config | empty | url    |
      | HTTP      | invalid_source | invalid_config | empty | source |
      | HTTP      | invalid_url    | invalid_config | empty | url    |

    @grpc
    Examples: gRPC
      | transport | database       | error          | logs  | stage  |
      | gRPC      | missing_source | invalid_config | empty | source |
      | gRPC      | missing_url    | invalid_config | empty | url    |
      | gRPC      | invalid_source | invalid_config | empty | source |
      | gRPC      | invalid_url    | invalid_config | empty | url    |
