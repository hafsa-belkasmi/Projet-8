/**
 * 
 * Classe de test : TripTriggerHandlerTests
 * Rôle            : Vérifier le comportement du trigger/handler de Trip__c lors
 *                   d’une mise à jour qui re-parent un voyage vers une autre
 *                   Opportunity, et s’assurer que le rollup asynchrone met bien
 *                   à jour les montants (Amount) des deux opportunités impactées.
 *
 * Ce que couvre ce test :
 *   - Événement AFTER UPDATE sur Trip__c avec changement d’Opportunity__c.
 *   - Déclenchement du traitement asynchrone (Queueable) de recalcul.
 *   - Mise à jour cohérente des Amount : ancienne opp remise à 0, nouvelle opp
 *     ajustée à Price__c * Participants__c.
 *
 * Bonnes pratiques démontrées :
 *   - Jeu de données minimal, isolé.
 *   - Usage de Test.startTest()/Test.stopTest() pour forcer l’exécution async.
 *   - Assertions claires sur les deux opportunités (avant/après déplacement).
 *
 * Cibles (couverture) :
 *   - TripTrigger/TripTriggerHandler
 *   - OpportunityRollupService (chemin async)
 * 
 */
//  Classe de test pour le trigger Trip__c
@IsTest
private class TripTriggerHandlerTests {

    /**
     * 
     * Test : afterUpdateReparentRollup
     * Objectif :
     *   - Re-parentage d’un Trip__c d’une Opportunity A vers une Opportunity B,
     *     puis vérification du rollup :
     *       • Amount(A) = 0 après le déplacement
     *       • Amount(B) = Price__c * Participants__c du Trip déplacé
     * Étapes :
     *   1) Créer 2 Accounts et 2 Opportunities (A1/Opp A1, A2/Opp A2).
     *   2) Créer un Trip lié à Opp A1 (Price=120, Qty=1).
     *   3) Mettre à jour le Trip : Opportunity__c = Opp A2, Price__c = 200.
     *   4) startTest/stopTest pour exécuter le Queueable de rollup.
     *   5) Vérifier Amount(Opp A1)=0 et Amount(Opp A2)=200.
     * 
     */
    //  Teste le comportement après mise à jour d’un Trip : 
    // Vérifie que le montant est bien recalculé si le Trip est déplacé vers une autre Opportunity
    @IsTest
    static void afterUpdateReparentRollup() {
        // 1) Création des comptes
        Account a1 = new Account(Name='A1'); insert a1;
        Account a2 = new Account(Name='A2'); insert a2;

        // 2) Création des opportunités rattachées
        Opportunity o1 = new Opportunity(
            Name='Opp A1',
            AccountId=a1.Id,
            StageName='Prospecting',
            CloseDate=Date.today().addDays(30)
        ); insert o1;

        Opportunity o2 = new Opportunity(
            Name='Opp A2',
            AccountId=a2.Id,
            StageName='Prospecting',
            CloseDate=Date.today().addDays(30)
        ); insert o2;

        // 3) Création + insertion d’un Trip lié à la première Opportunity
        Trip__c t = new Trip__c(
            Name='Trip',
            Account__c=a1.Id,
            Opportunity__c=o1.Id,
            Destination__c='City',
            Start_Date__c=Date.today(),
            End_Date__c=Date.today().addDays(1),
            Price__c=120,
            Participants__c=1
        );
        insert t;

        // 4) Mise à jour : re-parentage vers Opp A2 + nouveau prix
        t.Opportunity__c = o2.Id;
        t.Price__c = 200;

        // 5) Exécution avec fenêtre async (Queueable) forcée par start/stopTest
        Test.startTest();
        update t; // Déclenchement du trigger et du rollup via queueable
        Test.stopTest();

        // 6) Vérifications : Amount recalculé sur les deux opportunités
        Opportunity o1r = [SELECT Amount FROM Opportunity WHERE Id = :o1.Id];
        Opportunity o2r = [SELECT Amount FROM Opportunity WHERE Id = :o2.Id];

        // Assertions finales
        System.assertEquals(0, o1r.Amount, 'Old opportunity should be 0 after move');
        System.assertEquals(200, o2r.Amount, 'New opportunity should be updated');
    }

}
