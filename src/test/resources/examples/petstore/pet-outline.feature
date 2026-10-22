@regression
Feature: Create pets with every status (data-driven from petStatuses.json)

  Background:
    * url baseUrl

  Scenario Outline: Create a <status> pet and find it by status
    # one id per example row, so rows are independent
    * def id = newId()
    Given path 'pet'
    And request { id: '#(id)', name: '<name>', status: '<status>', photoUrls: ['https://example.com/p.jpg'] }
    When method post
    Then status 200
    And match response contains { id: '#(id)', name: '<name>', status: '<status>' }

    Given path 'pet', 'findByStatus'
    And param status = '<status>'
    And retry until responseStatus == 200 && response.some(x => x.id == id)
    When method get
    Then status 200
    * def listed = response.find(x => x.id == id)
    And match listed contains { name: '<name>', status: '<status>' }

    Given path 'pet', id
    When method delete
    Then status 200
    And match response.message == id + ''

    Examples:
      | read('classpath:examples/petstore/petStatuses.json') |
