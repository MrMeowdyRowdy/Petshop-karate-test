@regression
Feature: Pet list schema (match each with fuzzy matchers)

  Background:
    * url baseUrl

  @smoke
  Scenario Outline: findByStatus=<status> returns well-formed pets only with that status
    Given path 'pet', 'findByStatus'
    And param status = '<status>'
    # the public server sometimes answers 500 on big lists
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response == '#array'
    # shared data: only check the shape, never specific records
    And match each response contains
      """
      {
        id: '#number',
        name: '##string',
        status: '<status>',
        photoUrls: '#array',
        tags: '##array',
        category: '##object'
      }
      """
    # tag and category entries, when present, have their own shape
    And match each response[*].tags[*] == { id: '##number', name: '##string' }

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |
