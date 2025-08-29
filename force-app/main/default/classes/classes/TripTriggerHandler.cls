//  Classe de test pour le trigger Trip__c
@IsTest
private class TripTriggerHandlerTests {

    //  Teste le comportement après mise à jour d’un Trip : 
    // Vérifie que le montant est bien recalculé si le Trip est déplacé vers une autre Opportunity
    @IsTest
    static void afterUpdateReparentRollup() {
        // Création de deux comptes
        Account a1 = new Account(Name='A1'); insert a1;
        Account a2 = new Account(Name='A2'); insert a2;

        // Création de deux opportunités liées aux comptes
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

        // Création et insertion d’un Trip lié à la première Opportunity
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

        // Mise à jour : on change l’Opportunity et le prix
        t.Opportunity__c = o2.Id;
        t.Price__c = 200;

        // Exécution du test avec startTest/stopTest pour capturer le comportement async (Queueable)
        Test.startTest();
        update t; // Déclenchement du trigger et du rollup via queueable
        Test.stopTest();

        //  Vérification que les montants ont été mis à jour correctement
        Opportunity o1r = [SELECT Amount FROM Opportunity WHERE Id = :o1.Id];
        Opportunity o2r = [SELECT Amount FROM Opportunity WHERE Id = :o2.Id];

        //  Assertions
        System.assertEquals(0, o1r.Amount, 'Old opportunity should be 0 after move');
        System.assertEquals(200, o2r.Amount, 'New opportunity should be updated');
    }

}
