// Classe de service asynchrone pour recalculer les montants (Amount) des opportunités.
// Cette classe utilise l’interface Queueable pour exécuter le traitement en arrière-plan (asynchrone).
// Elle agrège les montants à partir des voyages (Trip__c) liés à chaque opportunité.

public with sharing class OpportunityRollupService implements Queueable {
    // Ensemble d’IDs d’opportunités à traiter.

    private Set<Id> oppIds;
 // Constructeur : prend un ensemble d’IDs d’opportunités et en fait une copie locale pour l’exécution.
    public OpportunityRollupService(Set<Id> oppIds) {
        this.oppIds = (oppIds == null) ? new Set<Id>() : oppIds.clone();
    }
// Méthode statique utilitaire pour déclencher la mise en file d'attente du traitement.
    // Vérifie que l’ensemble n’est pas vide avant d’enqueuer la job.
    public static void queue(Set<Id> oppIds) {
        if (oppIds == null || oppIds.isEmpty()) return;
        System.enqueueJob(new OpportunityRollupService(oppIds));
    }
// Méthode principale appelée automatiquement par la plateforme lors de l’exécution de la job Queueable.
    // Elle effectue le calcul du montant total pour chaque opportunité à partir des voyages associés.
    public void execute(QueueableContext qc) {
        Map<Id, Decimal> totals = new Map<Id, Decimal>();

        for (Trip__c t : [
            SELECT Opportunity__c, Price__c, Participants__c
            FROM Trip__c
            WHERE Opportunity__c IN :oppIds
        ]) {
            Decimal price = (t.Price__c == null) ? 0 : t.Price__c;
            Decimal qty   = (t.Participants__c == null) ? 0 : t.Participants__c;
            Decimal add   = price * qty;
            totals.put(t.Opportunity__c, (totals.containsKey(t.Opportunity__c) ? totals.get(t.Opportunity__c) : 0) + add);
        }

        List<Opportunity> updates = new List<Opportunity>();
        for (Id oppId : oppIds) {
            Opportunity o = new Opportunity(Id = oppId);
            o.Amount = totals.containsKey(oppId) ? totals.get(oppId) : 0;
            updates.add(o);
        }
        if (!updates.isEmpty()) update updates;
    }
}
