/**
 * 
 * Classe utilitaire de test : TripTestDataFactory
 * Rôle   : Fournir des fabriques (builders) simples et réutilisables pour créer
 *          rapidement des données de test isolées :
 *          - Account
 *          - Opportunity liée à un Account
 *          - Trip__c lié à un Account (et optionnellement à une Opportunity)
 *
 * Pourquoi une factory ?
 *   - Évite la duplication dans les classes de test.
 *   - Rend les tests plus lisibles et maintenables.
 *   - Centralise les valeurs par défaut (StageName, CloseDate, Destination, etc.).
 *
 * Bonnes pratiques démontrées :
 *   - Données insérées uniquement quand nécessaire (Trip__c retourné non inséré).
 *   - Valeurs par défaut valides (StageName/CloseDate) pour passer les validations.
 *
 * Usage type :
 *   Account a = TripTestDataFactory.makeAccount('ACME');
 *   Opportunity o = TripTestDataFactory.makeOpp(a, 'Opp A');
 *   Trip__c t = TripTestDataFactory.makeTrip(a, o, 100, 2, Date.today(), Date.today().addDays(1));
 *   insert t;
 *
 * Tests attendus :
 *   - Les enregistrements retournés sont valides pour les scénarios unitaires.
 *   - Possibilité de surcharger les champs dans les tests après la création.
 * 
 */
@IsTest
public class TripTestDataFactory {

    /**
     * 
     * makeAccount
     * Objectif : créer et insérer un Account minimalement valide.
     * Paramètres :
     *   - name : libellé à affecter au champ Name.
     * Retour :
     *   - Account inséré (avec Id disponible pour liaison).
     * 
     */
    // Crée et insère un compte (Account) avec le nom fourni
    public static Account makeAccount(String name) {
        Account a = new Account(Name = name);
        insert a; // Insertion dans la base de test
        return a;
    }

    /**
     * 
     * makeOpp
     * Objectif : créer et insérer une Opportunity liée à un Account donné.
     * Détails :
     *   - StageName défini sur 'Prospecting' (valeur valide).
     *   - CloseDate positionnée dans le futur pour satisfaire les validations.
     * Paramètres :
     *   - a    : compte parent (obligatoire).
     *   - name : libellé de l’opportunité.
     * Retour :
     *   - Opportunity insérée (Id disponible).
     * 
     */
    // Crée et insère une opportunité associée à un compte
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

    /**
     * 
     * makeTrip
     * Objectif : instancier un Trip__c prêt à être inséré dans le test appelant.
     * Remarque :
     *   - Cette méthode ne fait PAS l’insertion → l’appelant gère insert/rollback.
     * Paramètres :
     *   - a        : Account parent (obligatoire).
     *   - o        : Opportunity liée (optionnelle ; peut être null).
     *   - price    : Price__c (Decimal).
     *   - qty      : Participants__c (Integer).
     *   - startD   : Start_Date__c.
     *   - endD     : End_Date__c.
     * Retour :
     *   - Enregistrement Trip__c (non inséré).
     * 
     */
    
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
