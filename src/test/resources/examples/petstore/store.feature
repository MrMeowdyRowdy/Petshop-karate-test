@regression
Feature: Store orders and inventory

  Background:
    * url baseUrl
    * def orderId = callonce newId

  @smoke
  Scenario: Place, read and delete an order
    * def order = { id: '#(orderId)', petId: 1, quantity: 2, shipDate: '2026-01-01T10:00:00.000+0000', status: 'placed', complete: true }
    Given path 'store', 'order'
    And request order
    When method post
    Then status 200
    And match response contains { id: '#(orderId)', petId: 1, quantity: 2, status: 'placed', complete: true }

    Given path 'store', 'order', orderId
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response contains { id: '#(orderId)', quantity: 2, status: 'placed' }

    Given path 'store', 'order', orderId
    When method delete
    Then status 200
    And match response.message == orderId + ''

    Given path 'store', 'order', orderId
    And retry until responseStatus == 404
    When method get
    Then status 404
    And match response == { code: 1, type: 'error', message: 'Order not found' }

  @smoke
  Scenario: Inventory maps each status to a count
    Given path 'store', 'inventory'
    When method get
    Then status 200
    And match response == '#object'
    # the public data contains arbitrary status keys, so check the values, not the keys
    And match each karate.valuesOf(response) == '#number'
    And match response contains { available: '#number' }
