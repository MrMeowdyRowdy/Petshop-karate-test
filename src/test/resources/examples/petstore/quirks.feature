@regression @api-quirk
Feature: Documented API quirks (this is what the API really does, see README Findings)

  Background:
    * url baseUrl

  Scenario: Unknown status is not rejected, it returns an empty list
    Given path 'pet', 'findByStatus'
    And param status = 'not-a-status'
    When method get
    Then status 200
    And match response == []

  Scenario: Missing status parameter is not rejected either
    Given path 'pet', 'findByStatus'
    When method get
    Then status 200
    And match response == []

  Scenario: A non-numeric pet id is reported as 404 with a Java exception message
    Given path 'pet', 'abc'
    When method get
    Then status 404
    And match response.message contains 'NumberFormatException'

  Scenario: A non-numeric order id behaves the same way
    Given path 'store', 'order', 'abc'
    When method get
    Then status 404
    And match response.message contains 'NumberFormatException'

  Scenario: Deleting an unknown user gives 404 with an empty body
    Given path 'user', 'qa_missing_' + newId()
    When method delete
    Then status 404
    And match response == ''

  @public-only
  Scenario: An empty pet is accepted with 200 and gets a server-generated id
    Given path 'pet'
    And request {}
    When method post
    Then status 200
    And match response == { id: '#number', photoUrls: [], tags: [] }
    # clean up the junk record
    Given path 'pet', response.id
    When method delete
    Then status 200

  @public-only
  Scenario: A non-numeric id in the body gives 500 'something bad happened'
    Given path 'pet'
    And request { id: 'x' }
    When method post
    Then status 500
    And match response == { code: 500, type: 'unknown', message: 'something bad happened' }

  @public-only
  Scenario: Invalid JSON gives 400 'bad input'
    Given path 'pet'
    And header Content-Type = 'application/json'
    And request 'not json'
    When method post
    Then status 400
    And match response.message == 'bad input'
