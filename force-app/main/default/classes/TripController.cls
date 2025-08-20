public class TripController {

    public static void createTrip(String name, String destination, Date startDate, Integer participants, Id accountId) {
        if (participants <= 0) {
            throw new AuraHandledException('Participants must be greater than 0.');
        }

        Trip__c trip = new Trip__c(
            Name = name,
            Destination__c = destination,
            Start_Date__c = startDate,
            Participants__c = participants,
            Account__c = accountId
        );
        insert trip;
    }

    public static List<Trip__c> getAllTrips() {
        return [SELECT Id, Name, Destination__c, Start_Date__c, Participants__c, Account__c FROM Trip__c];
    }
}
