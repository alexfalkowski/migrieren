@startup @migrate
Feature: Report migration failures

  Scenario Outline: Report an unknown database
    When I request to migrate with <transport>:
      | database | missing |
      | version  | 1       |
    Then I should receive a not found migration from <transport>

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |

  Scenario Outline: Reject <case> migration version
    When I request to migrate with <transport>:
      | database | postgres  |
      | version  | <version> |
    Then I should receive an invalid argument migration from <transport>

    @http
    Examples: HTTP
      | transport | case      | version             |
      | HTTP      | zero      | 0                   |
      | HTTP      | oversized | 9223372036854775808 |

    @grpc
    Examples: gRPC
      | transport | case      | version             |
      | gRPC      | zero      | 0                   |
      | gRPC      | oversized | 9223372036854775808 |

  @clean
  Scenario Outline: Reject an invalid database connection for <database>
    When I request to migrate with <transport>:
      | database | <database> |
      | version  | 1          |
    Then I should receive an invalid migration from <transport>

    @http
    Examples: HTTP
      | transport | database             |
      | HTTP      | invalid_db           |
      | HTTP      | invalid_quoted_table |
      | HTTP      | invalid_port         |

    @grpc
    Examples: gRPC
      | transport | database             |
      | gRPC      | invalid_db           |
      | gRPC      | invalid_quoted_table |
      | gRPC      | invalid_port         |

  @clean
  Scenario Outline: Return diagnostics for a migration failure on <database>
    When I request to migrate with <transport>:
      | database | <database> |
      | version  | <version>  |
    Then I should receive an invalid migration from <transport>
    And I should receive failure diagnostics from <transport>:
      | error | <error> |
      | logs  | <logs>  |
      | stage | <stage> |

    @http
    Examples: HTTP
      | transport | database                        | version | error             | logs    | stage  |
      | HTTP      | missing_source                  | 1       | invalid_config    | empty   | source |
      | HTTP      | missing_url                     | 1       | invalid_config    | empty   | url    |
      | HTTP      | invalid_source                  | 1       | invalid_config    | empty   | source |
      | HTTP      | invalid_url                     | 1       | invalid_config    | empty   | url    |
      | HTTP      | invalid_incomplete_quoted_table | 1       | invalid_config    | empty   | url    |
      | HTTP      | postgres                        | 3       | invalid_migration | present |        |

    @grpc
    Examples: gRPC
      | transport | database                        | version | error             | logs    | stage  |
      | gRPC      | missing_source                  | 1       | invalid_config    | empty   | source |
      | gRPC      | missing_url                     | 1       | invalid_config    | empty   | url    |
      | gRPC      | invalid_source                  | 1       | invalid_config    | empty   | source |
      | gRPC      | invalid_url                     | 1       | invalid_config    | empty   | url    |
      | gRPC      | invalid_incomplete_quoted_table | 1       | invalid_config    | empty   | url    |
      | gRPC      | postgres                        | 3       | invalid_migration | present |        |
