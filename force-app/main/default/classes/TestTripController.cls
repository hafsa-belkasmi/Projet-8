@isTest
public class TestTripController {
    @isTest
    static void testCreateTrip() {
        Account acc = new Account(Name='Test Client');
        insert acc;

        Test.startTest();
        TripController.createTrip('Voyage Test', 'Rome', Date.today(), 10, acc.Id);
        Test.stopTest();

        List<Trip__c> trips = [SELECT Name FROM Trip__c WHERE Name = 'Voyage Test'];
        System.assertEquals(1, trips.size());
    }

    @isTest
    static void testGetAllTrips() {
        List<Trip__c> allTrips = TripController.getAllTrips();
        System.assert(allTrips != null);
    }
}
