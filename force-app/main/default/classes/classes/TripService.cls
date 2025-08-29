// Classe de service pour gérer les opérations métiers liées à l’objet personnalisé Trip__c.
// Elle contient des méthodes CRUD, ainsi qu’un calcul du chiffre d'affaires (revenue) pour une opportunité.

public with sharing class TripService {

    // Méthode pour créer une liste de voyages (Trip__c)
    // ➤ Valide que chaque voyage possède un compte lié (Account__c), sinon une erreur est ajoutée.
    // ➤ Utilise Database.insert en mode allOrNone=false pour insérer même si certaines lignes échouent.
    public static Database.SaveResult[] createTrips(List<Trip__c> trips) {
        for (Trip__c t : trips) {
            if (t.Account__c == null) t.addError('Account is required.');
        }
        return Database.insert(trips, false);
    }

    // Méthode pour récupérer tous les voyages associés à un compte donné.
    // ➤ Triés par date de début croissante (Start_Date__c).
    public static List<Trip__c> getTripsByAccount(Id accountId) {
        return [
            SELECT Id, Name, Destination__c, Start_Date__c, End_Date__c, Price__c, Participants__c,
                   Account__c, Opportunity__c
            FROM Trip__c
            WHERE Account__c = :accountId
            ORDER BY Start_Date__c ASC NULLS LAST
        ];
    }

    // Méthode pour mettre à jour une liste de voyages.
    // ➤ Utilise Database.update en mode allOrNone=false pour permettre des mises à jour partielles.
    public static Database.SaveResult[] updateTrips(List<Trip__c> trips) {
        return Database.update(trips, false);
    }

    // Méthode pour supprimer une liste de voyages via leurs IDs.
    // ➤ Commence par récupérer les enregistrements à supprimer via une requête SOQL.
    public static Database.DeleteResult[] deleteTrips(List<Id> tripIds) {
        List<Trip__c> toDelete = [SELECT Id FROM Trip__c WHERE Id IN :tripIds];
        return Database.delete(toDelete, false);
    }

    // Méthode pour calculer le chiffre d’affaires total généré par une opportunité.
    // ➤ Multiplie le prix (Price__c) par le nombre de participants (Participants__c) pour chaque voyage.
    // ➤ Retourne la somme totale pour tous les voyages liés à l’opportunité donnée.
    public static Decimal computeRevenueForOpportunity(Id opportunityId) {
        Decimal total = 0;
        for (Trip__c t : [
            SELECT Price__c, Participants__c
            FROM Trip__c WHERE Opportunity__c = :opportunityId
        ]) {
            Decimal price = (t.Price__c == null) ? 0 : t.Price__c;
            Decimal qty   = (t.Participants__c == null) ? 0 : t.Participants__c;
            total += price * qty;
        }
        return total;
    }
}
