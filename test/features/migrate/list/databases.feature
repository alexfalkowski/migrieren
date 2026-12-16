@startup @list
Feature: List configured migration targets

  Scenario Outline: List logical database names in configuration order
    When I request configured databases with <transport>
    Then I should receive configured databases from <transport>:
      | database                        |
      | postgres                        |
      | invalid_source                  |
      | missing_source                  |
      | missing_url                     |
      | invalid_url                     |
      | invalid_db                      |
      | invalid_quoted_table            |
      | invalid_incomplete_quoted_table |
      | invalid_port                    |
      | github                          |
      | timeout                         |
      | logs                            |

    @http
    Examples: HTTP
      | transport |
      | HTTP      |

    @grpc
    Examples: gRPC
      | transport |
      | gRPC      |
