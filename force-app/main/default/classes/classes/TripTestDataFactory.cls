// Classe utilitaire de test : permet de créer rapidement des données de test (Account, Opportunity, Trip)
@IsTest
public class TripTestDataFactory {

    // Crée et insère un compte (Account) avec le nom fourni
    public static Account makeAccount(String name) {
        Account a = new Account(Name = name);
        insert a; // Insertion dans la base de test
        return a;
    }

    // 🔹 Crée et insère une opportunité associée à un compte
    public static Opportunity makeOpp(Account a, String name) {
        Opportunity o = new Opportunity(
            Name = name,
            AccountId = a.Id, // Liaison avec le compte fourni
            StageName = 'Prospecting', // Étape obligatoire
            CloseDate = Date.today().addDays(30) // Date de clôture future
        );
        insert o; // Insertion dans la base de test
        return o;
    }

    //  Crée un objet Trip__c (voyage) lié à un compte et éventuellement une opportunité
    //  Cette méthode retourne simplement le Trip, elle ne l'insère pas : insertion à faire manuellement
    public static Trip__c makeTrip(Account a, Opportunity o, Decimal price, Integer qty, Date startD, Date endD) {
        return new Trip__c(
            Name = 'Trip',
            Account__c = a.Id, // Liaison avec le compte
            Opportunity__c = (o == null ? null : o.Id), // Optionnel : opportunité liée
            Destination__c = 'City',
            Start_Date__c = startD,
            End_Date__c = endD,
            Price__c = price,
            Participants__c = qty
        );
    }
}
