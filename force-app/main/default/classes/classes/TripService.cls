/**
 * Classe : TripService
 * Rôle   : Regrouper les opérations métier autour de l’objet personnalisé Trip__c :
 *          - CRUD en masse (create / read / update / delete)
 *          - Calcul de chiffre d’affaires (revenu) pour une Opportunity
 *
 * Gouvernance & Bulk-safety
 *   - Toutes les opérations DML se font en liste (bulk) ; allOrNone=false pour
 *     tolérer les erreurs unitaires sans bloquer l’ensemble.
 *   - Aucune requête SOQL ou DML à l’intérieur d’une boucle imbriquée.
 *
 * Sécurité
 *   - with sharing → respecte les règles de partage sur Trip__c.
 *
 * Tests attendus
 *   - Création avec Account__c manquant → addError.
 *   - Lecture triée par Start_Date__c (ASC, NULLS LAST).
 *   - Update/Delete partiels (allOrNone=false).
 *   - Calcul du revenu : Σ(Price__c * Participants__c) avec gestion des nulls.
 */
// Classe de service pour gérer les opérations métiers liées à l’objet personnalisé Trip__c.
// Elle contient des méthodes CRUD, ainsi qu’un calcul du chiffre d'affaires (revenue) pour une opportunité.
public with sharing class TripService {

    /**
     * createTrips
     * Objectif : insérer en masse des Trip__c en validant la présence d’un Account__c.
     * Règles :
     *   - Si Account__c est nul → addError sur l’enregistrement concerné.
     *   - Insertion en mode allOrNone=false pour ne pas bloquer le lot complet.
     * Paramètre :
     *   - trips : liste des voyages à créer.
     * Retour :
     *   - Database.SaveResult[] correspondant à chaque enregistrement.
     */
    
    public static Database.SaveResult[] createTrips(List<Trip__c> trips) {
        for (Trip__c t : trips) {
            if (t.Account__c == null) t.addError('Account is required.');
        }
        return Database.insert(trips, false);
    }

    /**
     * getTripsByAccount
     * Objectif : récupérer les voyages d’un compte donné, triés par date de début.
     * Paramètre :
     *   - accountId : Id du compte concerné.
     * Retour :
     *   - Liste de Trip__c ordonnée par Start_Date__c ASC (NULLS LAST).
     */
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

    /**
     * updateTrips
     * Objectif : mettre à jour en masse une liste de Trip__c.
     * Comportement :
     *   - DML en liste, allOrNone=false → mises à jour partielles autorisées.
     * Paramètre :
     *   - trips : liste des voyages à mettre à jour.
     * Retour :
     *   - Database.SaveResult[] pour chaque enregistrement.
     */
    // Méthode pour mettre à jour une liste de voyages.
    // ➤ Utilise Database.update en mode allOrNone=false pour permettre des mises à jour partielles.
    public static Database.SaveResult[] updateTrips(List<Trip__c> trips) {
        return Database.update(trips, false);
    }

    /**
     *
     * deleteTrips
     * Objectif : supprimer en masse des Trip__c à partir de leurs Ids.
     * Etapes :
     *   1) Requête SOQL pour charger uniquement les Ids concernés.
     *   2) DML delete en liste, allOrNone=false.
     * Paramètre :
     *   - tripIds : liste des Ids de Trip__c à supprimer.
     * Retour :
     *   - Database.DeleteResult[] pour chaque suppression.
     */
    // Méthode pour supprimer une liste de voyages via leurs IDs.
    // ➤ Commence par récupérer les enregistrements à supprimer via une requête SOQL.
    public static Database.DeleteResult[] deleteTrips(List<Id> tripIds) {
        List<Trip__c> toDelete = [SELECT Id FROM Trip__c WHERE Id IN :tripIds];
        return Database.delete(toDelete, false);
    }

    /**
     *
     * computeRevenueForOpportunity
     * Objectif : calculer le chiffre d’affaires (Amount théorique) d’une Opportunity
     *            en sommant Price__c * Participants__c de tous les Trip__c liés.
     * Null-safety :
     *   - Price__c et Participants__c nuls traités comme 0.
     * Paramètre :
     *   - opportunityId : Id de l’Opportunity cible.
     * Retour :
     *   - Decimal : somme agrégée des montants calculés.
     * 
     */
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
