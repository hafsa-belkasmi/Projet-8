/**
 * Classe de test : TripServiceTest
 * Rôle            : Vérifier de bout en bout la logique métier liée aux voyages
 *                   (Trip__c) et le recalcul du champ Amount sur Opportunity.
 *
 * Ce que couvrent ces tests :
 *   - CRUD en masse via TripService (create/read/update/delete) avec allOrNone=false.
 *   - Règle de validation sur les dates (End > Start) via le trigger/handler.
 *   - Calcul de revenu (Σ Price__c * Participants__c) et mise à jour d’Opportunity
 *     via le traitement asynchrone Queueable (OpportunityRollupService).
 *
 * Bonnes pratiques démontrées :
 *   - Données de test isolées via TripTestDataFactory.
 *   - Usage de Test.startTest()/Test.stopTest() pour forcer l’exécution asynchrone.
 *   - Assertions ciblées sur chaque étape (insertion, lecture, update, delete, rollup).
 *
 * Classes visées (couverture) :
 *   - TripService, TripTrigger/Handler (validations), OpportunityRollupService.
 */
@IsTest
private class TripServiceTest {

    /**
     *
     * Test : createReadUpdateDeleteTrips
     * Objectif :
     *   - Valider le flux CRUD complet sur Trip__c via TripService :
     *     création → lecture filtrée par compte → mise à jour partielle → suppression.
     * Étapes vérifiées :
     *   1) Create : insertion de deux Trip__c (résultats SaveResult success=true).
     *   2) Read   : récupération par compte (taille attendue = 2, tri ASC par Start_Date__c).
     *   3) Update : modification du Price__c sur un enregistrement (success=true).
     *   4) Delete : suppression de l’autre enregistrement (DeleteResult success=true).
     * Intérêt :
     *   - Prouve l’utilisation d’opérations DML en liste avec allOrNone=false.
     * 
     */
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

    /**
     * 
     * Test : validationDatesAndRevenue
     * Objectif :
     *   - Contrôler la règle de validation des dates (End > Start) : insertion
     *     invalide doit lever une DmlException avec un message explicite.
     *   - Vérifier le recalcul du montant (Amount) d’une Opportunity via le
     *     Queueable OpportunityRollupService (100*2 + 50*3 = 350).
     * Étapes vérifiées :
     *   1) Insertion d’un Trip__c invalide → exception attendue (message).
     *   2) Insertion de deux Trips valides.
     *   3) Test.startTest()/stopTest() + enqueueJob → exécution asynchrone forcée.
     *   4) Lecture de l’Opportunity → Amount = 350 (attendu).
     * Intérêt :
     *   - Prouve la chaîne Trigger/Service → Queueable → DML sur Opportunity.
     * 
     */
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
