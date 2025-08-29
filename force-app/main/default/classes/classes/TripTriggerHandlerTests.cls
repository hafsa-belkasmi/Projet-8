//  Classe de test pour vérifier le recalcul automatique des montants
@IsTest
private class TripTriggerHandlerTests {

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

        // ▶Démarrage du test pour capturer les appels asynchrones (queueable)
        Test.startTest();
        update t; // Le trigger va lancer un job Queueable pour recalculer le montant
        Test.stopTest();

        // Récupération des nouvelles valeurs des opportunités
        Opportunity o1r = [SELECT Amount FROM Opportunity WHERE Id = :o1.Id];
        Opportunity o2r = [SELECT Amount FROM Opportunity WHERE Id = :o2.Id];

        //  Vérification des résultats
        System.assertEquals(0, o1r.Amount, 'Old opportunity should be 0 after move');
        System.assertEquals(200, o2r.Amount, 'New opportunity should be updated');
    }
}
