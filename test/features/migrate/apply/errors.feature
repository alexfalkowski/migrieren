@startup @apply
Feature: Report migration application failures

  Scenario Outline: Report an unknown database
    When I request to apply migrations with <transport>:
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

  Scenario Outline: Report invalid migration configuration for <database>
    When I request to apply migrations with <transport>:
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
