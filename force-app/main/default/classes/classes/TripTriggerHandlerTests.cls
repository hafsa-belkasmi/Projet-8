/**
 * 
 * Classe de test : TripTriggerHandlerTests
 * Rôle            : Vérifier le recalcul automatique du champ Amount des
 *                   Opportunity lorsqu’un Trip__c change d’Opportunity.
 *
 * Ce que couvre ce test :
 *   • Événement AFTER UPDATE sur Trip__c avec re-parentage (Opportunity__c modifié).
 *   • Déclenchement du traitement asynchrone (Queueable) de rollup.
 *   • Mise à jour cohérente des deux opportunités impactées.
 *
 * Bonnes pratiques démontrées :
 *   • Données de test minimales et isolées.
 *   • Usage de Test.startTest()/Test.stopTest() pour exécuter l’asynchrone.
 *   • Assertions explicites sur l’ancienne et la nouvelle Opportunity.
 *
 * Cibles (couverture) :
 *   • TripTrigger / TripTriggerHandler
 *   • OpportunityRollupService (chemin asynchrone)
 * 
 */
@IsTest
private class TripTriggerHandlerTests {

    /**
     *
     * Test : afterUpdateReparentRollup
     * Objectif :
     *   • Déplacer un Trip__c d’une Opportunity A vers une Opportunity B,
     *     puis vérifier le rollup asynchrone :
     *       - Amount(A) = 0 après le déplacement
     *       - Amount(B) = Price__c * Participants__c du Trip déplacé (200*1=200)
     *
     * Étapes :
     *   1) Créer 2 Accounts (A1, A2) et 2 Opportunities (Opp A1, Opp A2).
     *   2) Insérer un Trip__c lié à Opp A1 (Price__c=120, Participants__c=1).
     *   3) Mettre à jour le Trip__c : Opportunity__c = Opp A2, Price__c = 200.
     *   4) Encadrer l’update par startTest/stopTest pour exécuter le Queueable.
     *   5) Relire Opp A1 et Opp A2 et valider Amount = 0 / 200.
     *
     * Intérêt :
     *   • Prouver la chaîne Trigger → Queueable → DML sur Opportunity.
     *   • Garantir la cohérence des montants lors d’un re-parentage.
     * 
     */
    //  Test : Recalcul du montant quand un Trip change d'Opportunity
    @IsTest
    static void afterUpdateReparentRollup() {
        // Création de deux comptes de test
        Account a1 = new Account(Name='A1'); insert a1;
        Account a2 = new Account(Name='A2'); insert a2;

        //  Création de deux opportunités, chacune liée à un compte différent
        Opportunity o1 = new Opportunity(
            Name='Opp A1', AccountId=a1.Id, StageName='Prospecting', CloseDate=Date.today().addDays(30)
        ); insert o1;

        Opportunity o2 = new Opportunity(
            Name='Opp A2', AccountId=a2.Id, StageName='Prospecting', CloseDate=Date.today().addDays(30)
        ); insert o2;

        //  Création et insertion d’un Trip lié à la première opportunité
        Trip__c t = new Trip__c(
            Name='Trip', Account__c=a1.Id, Opportunity__c=o1.Id,
            Destination__c='City', Start_Date__c=Date.today(), End_Date__c=Date.today().addDays(1),
            Price__c=120, Participants__c=1
        );
        insert t;

        // Mise à jour du Trip : changement d’opportunité et de prix
        t.Opportunity__c = o2.Id;
        t.Price__c = 200;

        // Démarrage du test pour capturer les appels asynchrones (queueable)
        Test.startTest();
        update t; // Le trigger va lancer un job Queueable pour recalculer le montant
        Test.stopTest();

        // Récupération des nouvelles valeurs des opportunités
        Opportunity o1r = [SELECT Amount FROM Opportunity WHERE Id = :o1.Id];
        Opportunity o2r = [SELECT Amount FROM Opportunity WHERE Id = :o2.Id];

        // Vérification des résultats
        System.assertEquals(0, o1r.Amount, 'Old opportunity should be 0 after move');
        System.assertEquals(200, o2r.Amount, 'New opportunity should be updated');
    }
}
