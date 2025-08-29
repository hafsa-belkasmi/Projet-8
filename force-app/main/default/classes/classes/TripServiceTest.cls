// Classe de test pour le service TripService et le processus de rollup dans OpportunityRollupService
@IsTest
private class TripServiceTest {

    // Test principal : tester les opérations CRUD (Create, Read, Update, Delete) sur l’objet Trip__c
    @IsTest
    static void createReadUpdateDeleteTrips() {
        // Création de données de test : un compte et une opportunité associée
        Account a = TripTestDataFactory.makeAccount('Acme');
        Opportunity o = TripTestDataFactory.makeOpp(a, 'Acme – Group Trip');

        // Création de deux voyages (Trip__c) via la fabrique de test
        Trip__c t1 = TripTestDataFactory.makeTrip(a, o, 100, 5, Date.today(), Date.today().addDays(3));
        Trip__c t2 = TripTestDataFactory.makeTrip(a, o, 200, 2, Date.today().addDays(10), Date.today().addDays(12));

        // Appel de la méthode de création de voyages
        Database.SaveResult[] res = TripService.createTrips(new List<Trip__c>{ t1, t2 });
        System.assertEquals(true, res[0].isSuccess()); // Vérifie que t1 est bien inséré
        System.assertEquals(true, res[1].isSuccess()); // Vérifie que t2 est bien inséré

        // Lecture : récupération des voyages pour ce compte
        List<Trip__c> trips = TripService.getTripsByAccount(a.Id);
        System.assertEquals(2, trips.size()); // Vérifie qu'on récupère bien les deux voyages

        // Mise à jour : modification du prix du premier voyage
        trips[0].Price__c = 150;
        Database.SaveResult[] upd = TripService.updateTrips(new List<Trip__c>{ trips[0] });
        System.assertEquals(true, upd[0].isSuccess()); // Vérifie que l’update fonctionne

        // Suppression : suppression du deuxième voyage
        Database.DeleteResult[] del = TripService.deleteTrips(new List<Id>{ trips[1].Id });
        System.assertEquals(true, del[0].isSuccess()); // Vérifie que le delete fonctionne
    }

    //  Test de validation de la logique métier et du calcul du revenu
    @IsTest
    static void validationDatesAndRevenue() {
        // Données de test : un compte et une opportunité
        Account a = TripTestDataFactory.makeAccount('Globex');
        Opportunity o = TripTestDataFactory.makeOpp(a, 'Globex – Tour');

        // Cas invalide : date de fin avant la date de début → doit générer une erreur
        Trip__c bad = TripTestDataFactory.makeTrip(a, o, 100, 1, Date.today(), Date.today().addDays(-1));
        try {
            insert bad; // Doit échouer
            System.assert(false, 'Should have thrown error'); // Échec attendu
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('End date must be after start date.')); // Vérifie le message d'erreur
        }

        // Cas valide : deux voyages avec des prix/quantités différentes
        Trip__c t1 = TripTestDataFactory.makeTrip(a, o, 100, 2, Date.today(), Date.today().addDays(1));
        Trip__c t2 = TripTestDataFactory.makeTrip(a, o, 50, 3, Date.today(), Date.today().addDays(2));
        insert new List<Trip__c>{ t1, t2 };

        // Test du processus asynchrone Queueable : recalcul du montant (Amount) dans l’opportunité
        Test.startTest();
        System.enqueueJob(new OpportunityRollupService(new Set<Id>{ o.Id }));
        Test.stopTest();

        // Vérifie que le montant est correctement mis à jour (100*2 + 50*3 = 200 + 150 = 350)
        Opportunity fresh = [SELECT Amount FROM Opportunity WHERE Id = :o.Id];
        System.assertEquals(100*2 + 50*3, fresh.Amount);
    }
}
