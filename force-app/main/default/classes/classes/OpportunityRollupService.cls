/**
 * Classe : OpportunityRollupService
 * Rôle   : Recalculer le champ Amount des Opportunity à partir des voyages
 *          (Trip__c) liés, en exécutant le traitement en arrière-plan.
 *
 * Pourquoi Queueable ?
 *   - Sortir du contexte synchrone (trigger / écran) pour éviter les limites.
 *   - Permettre le traitement en masse et, si besoin, le chaînage de jobs.
 *
 * Gouvernance & Bulk-safety :
 *   - 1 seule requête SOQL sur Trip__c pour l’ensemble des oppIds.
 *   - 1 seul DML update en liste sur Opportunity.
 *   - Aucune requête/DML dans une boucle.
 *
 * Sécurité :
 *   - with sharing → respecte les règles de partage sur Opportunity/Trip__c.
 *   - Écrit uniquement le champ Amount des Opportunity ciblées.
 *
 * Points d’extension (idées futures) :
 *   - Passer en Batch Apex si le volume d’oppIds est très important.
 *   - Gérer le multi-monnaie (CurrencyIsoCode) si nécessaire.
 *   - Journaliser les montants agrégés pour audit/traçabilité.
 *
 * Dépendances :
 *   - Objet personnalisé Trip__c (Price__c, Participants__c, Opportunity__c).
 *
 * Tests attendus :
 *   - Cas sans Trip__c → Amount = 0.
 *   - Cas avec plusieurs Trip__c → Amount = Σ (Price__c * Participants__c).
 *   - Null safety : Price__c/Participants__c nuls traités comme 0.
 *   - Appel via queue(Set<Id>) et exécution asynchrone vérifiée.
 */
public with sharing class OpportunityRollupService implements Queueable {

    
    // Données d’entrée : identifiants d’Opportunity à recalculer (copie défensive)

    // Ensemble d’IDs d’opportunités à traiter.
    private Set<Id> oppIds;

    /**
     * Constructeur
     * Objectif : stocker une copie locale des IDs à traiter (évite les effets
     *            de bord si l’appelant modifie sa collection après l’appel).
     * Paramètres :
     *   - oppIds : Set<Id> des Opportunity concernées (peut être null).
     */
    // Constructeur : prend un ensemble d’IDs d’opportunités et en fait une copie locale pour l’exécution.
    public OpportunityRollupService(Set<Id> oppIds) {
        this.oppIds = (oppIds == null) ? new Set<Id>() : oppIds.clone();
    }

    /**
     * Utilitaire statique : queue
     * Objectif : enfile le job dans la file asynchrone si la collection n’est
     *            pas vide.
     * Paramètres :
     *   - oppIds : Set<Id> des Opportunity à recalculer.
     * Post-conditions :
     *   - Un job Queueable est enfilé (System.enqueueJob) ou rien si vide.
     */
    // Méthode statique utilitaire pour déclencher la mise en file d'attente du traitement.
    // Vérifie que l’ensemble n’est pas vide avant d’enqueuer la job.
    public static void queue(Set<Id> oppIds) {
        if (oppIds == null || oppIds.isEmpty()) return;
        System.enqueueJob(new OpportunityRollupService(oppIds));
    }

    /**
     * Méthode Queueable : execute
     * Objectif :
     *   1) Récupérer tous les Trip__c liés aux oppIds.
     *   2) Agréger, par Opportunity__c, Σ(Price__c * Participants__c),
     *      en considérant les nulls comme 0.
     *   3) Mettre à jour Amount des Opportunity en une seule opération DML.
     * Gouvernance :
     *   - 1 SOQL (sur Trip__c) + 1 DML en liste (update Opportunity).
     * Exceptions :
     *   - Laisse remonter les exceptions système (plateforme gère le log du job).
     */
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
