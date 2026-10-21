@regression
Feature: User lifecycle (create -> login -> get -> update -> delete -> 404)

  Background:
    * url baseUrl
    * def userId = callonce newId
    * def username = 'qa_' + userId

  @smoke
  Scenario: Full user lifecycle
    * def user = { id: '#(userId)', username: '#(username)', firstName: 'Ada', lastName: 'Lovelace', email: 'ada@example.com', password: 's3cret', phone: '555-0100', userStatus: 1 }
    Given path 'user'
    And request user
    When method post
    Then status 200
    And match response == { code: 200, type: 'unknown', message: '#(userId + "")' }

    Given path 'user', 'login'
    And param username = username
    And param password = 's3cret'
    When method get
    Then status 200
    # login always succeeds; the session token is just a message
    And match response.message == '#regex logged in user session:\\d+'

    Given path 'user', username
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response contains { id: '#(userId)', username: '#(username)', firstName: 'Ada', email: 'ada@example.com' }

    * set user.firstName = 'Grace'
    Given path 'user', username
    And request user
    When method put
    Then status 200

    Given path 'user', username
    And retry until response.firstName == 'Grace'
    When method get
    Then status 200
    And match response.lastName == 'Lovelace'

    Given path 'user', username
    When method delete
    Then status 200
    And match response.message == username

    Given path 'user', username
    And retry until responseStatus == 404
    When method get
    Then status 404
    And match response == { code: 1, type: 'error', message: 'User not found' }
