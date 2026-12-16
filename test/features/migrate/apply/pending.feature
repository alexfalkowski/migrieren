@startup @apply
Feature: Apply pending migrations

  @clean
  Scenario Outline: Apply all pending migrations to an unapplied database
    When I request to apply migrations with <transport>:
      | database | logs |
    Then I should receive a successful migration from <transport>:
      | database | logs |
      | version  | 40   |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Catch up from a partially migrated database
    Given the logs database is at migration version 20 with <transport>
    When I request to apply migrations with <transport>:
      | database | logs |
    Then I should receive a successful migration from <transport>:
      | database | logs |
      | version  | 40   |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  @clean
  Scenario Outline: Succeed when the database is already at the latest version
    Given the logs database is at migration version 40 with <transport>
    When I request to apply migrations with <transport>:
      | database | logs |
    Then I should receive a successful migration from <transport>:
      | database | logs |
      | version  | 40   |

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
    When I request to apply migrations with <transport>:
      | database | logs |
    Then I should receive truncated migration logs from <transport>:
      | max | 20 |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
