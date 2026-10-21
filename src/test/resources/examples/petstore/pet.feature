@regression @parallel=false
Feature: Pet lifecycle (create -> get -> update -> find by status -> delete -> 404)

  # Scenarios share one pet and depend on each other, so @parallel=false keeps them in order (Karate also parallelizes scenarios).
  # Each feature draws its own id, so other features can still run alongside.
  Background:
    * url baseUrl
    * def petData = read('classpath:examples/petstore/petData.json')
    * def petId = callonce newId
    * print 'Using petId: ' + petId

  @smoke
  Scenario: Create a new pet
    * def newPet = petData.newPet
    * newPet.id = petId
    Given path 'pet'
    And request newPet
    When method post
    Then status 200
    And match response.id == petId
    And match response.name == 'doggo-create-test'
    And match response.status == 'available'

  @smoke
  Scenario: Get the pet by ID
    # a fresh write can be invisible for a moment on the public server
    Given path 'pet', petId
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response.id == petId
    And match response.name == 'doggo-create-test'
    And match response.status == 'available'

  @smoke
  Scenario: Update the pet's name and mark it as sold
    * def updatedPet = petData.updatedPet
    * updatedPet.id = petId
    Given path 'pet'
    And request updatedPet
    When method put
    Then status 200
    And match response.id == petId
    And match response.name == 'doggo-updated-test'
    And match response.status == 'sold'

  Scenario: Get pets by status "sold" lists the updated pet
    * def updatedPet = petData.updatedPet
    * updatedPet.id = petId
    Given path 'pet', 'findByStatus'
    And param status = 'sold'
    And retry until responseStatus == 200 && response.some(x => x.id == petId)
    When method get
    Then status 200
    And match response contains updatedPet

  @smoke
  Scenario: Delete the pet, then it is gone
    Given path 'pet', petId
    When method delete
    Then status 200
    And match response == { code: 200, type: 'unknown', message: '#(petId + "")' }

    Given path 'pet', petId
    And retry until responseStatus == 404
    When method get
    Then status 404
    And match response == { code: 1, type: 'error', message: 'Pet not found' }
