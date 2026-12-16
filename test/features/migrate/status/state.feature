@startup @status
Feature: Inspect migration status

  @clean
  Scenario Outline: Report an unapplied database at version zero
    When I request migration status with <transport>:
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

  @clean
  Scenario Outline: Report the recorded clean version
    Given the postgres database is at migration version 1 with <transport>
    When I request migration status with <transport>:
      | database | postgres |
    Then I should receive a migration status from <transport>:
      | database | postgres |
      | version  | 1        |
      | state    | clean    |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Report the version of a failed migration as dirty
    Given I request to migrate with <transport>:
      | database | postgres |
      | version  | 3        |
    And I should receive an invalid migration from <transport>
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

  @clean
  Scenario Outline: Report a dirty database at version zero
    Given the postgres database has a dirty unapplied migration
    When I request migration status with <transport>:
      | database | postgres |
    Then I should receive a migration status from <transport>:
      | database | postgres |
      | version  | 0        |
      | state    | dirty    |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Inspect a database with a missing migration source
    When I request migration status with <transport>:
      | database | missing_source |
    Then I should receive a migration status from <transport>:
      | database | missing_source |
      | version  | 0              |
      | state    | unapplied      |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
