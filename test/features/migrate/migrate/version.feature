@startup @migrate
Feature: Migrate to an explicit version

  @clean
  Scenario Outline: Create the schema in an unapplied database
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

  @clean
  Scenario Outline: Succeed when the target version is already applied
    Given the postgres database is at migration version 1 with <transport>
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

  @clean
  Scenario Outline: Upgrade from version 1 to version 2
    Given the postgres database is at migration version 1 with <transport>
    When I request to migrate with <transport>:
      | database | postgres |
      | version  | 2        |
    Then I should receive a successful migration from <transport>:
      | database | postgres |
      | version  | 2        |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Roll back version 2 and preserve the version 1 schema
    Given the postgres database is at migration version 2 with <transport>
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

  @clean
  Scenario Outline: Truncate logs to the configured maximum
    When I request to migrate with <transport>:
      | database | logs |
      | version  | 40   |
    Then I should receive a successful migration from <transport>:
      | database | logs |
      | version  | 40   |
    And I should receive truncated migration logs from <transport>:
      | max | 20 |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
