
// Classe : CommandeTriggerHandler
// Rôle   : Centralise la logique des événements du trigger sur l’objet
//          Commande__c afin de garder un trigger fin et testable.
// 
// Règles métier couvertes :
//   1) Un compte ne peut avoir qu’UNE seule Commande__c au statut "Brouillon".
//   2) Après insertion/mise à jour, recalculer le montant des commandes
//      en "Brouillon" ou dont la quantité a changé.
//   3) Méthode validateCommandes(List<Order>) fournie uniquement pour
//      respecter une signature attendue ailleurs (compatibilité de compilation).
//
// Gouvernance :
//   - 1 requête SOQL agrégée max dans beforeInsert (GROUP BY).
//   - Aucun DML réalisé dans cette classe (le DML éventuel est côté CalculMontant).
//   - Aucune requête en boucle.
// 
// Sécurité :
//   - addError() bloque l’insertion si la règle "un brouillon par compte" est violée.
//
// Remarque : si le volume de commandes à recalculer devient important,
//            envisager un traitement asynchrone (Queueable/Bulkification avancée).

public class CommandeTriggerHandler {

    /**
     * Événement : BEFORE INSERT
     * Objectif  : Empêcher la création de plusieurs commandes "Brouillon"
     *             pour un même compte.
     *
     * Algorithme :
     *   1) Collecter les Id de Compte__c des nouvelles commandes en "Brouillon".
     *   2) Compter en base, par compte, les brouillons déjà existants (SOQL + GROUP BY).
     *   3) Compter, dans la transaction courante, les brouillons en cours d’insertion.
     *   4) Bloquer via addError() si (déjàEnBase + enMémoire) ≥ 1.
     *
     * @param commandes  Liste des enregistrements Commande__c à insérer.
     */
    public static void beforeInsert(List<Commande__c> commandes) {
        Set<Id> compteIds = new Set<Id>(); // Comptes liés aux nouvelles commandes

        System.debug(' Début beforeInsert');

        // 1) Collecte des comptes concernés par des commandes "Brouillon"
        for (Commande__c cmd : commandes) {
            if (cmd.Statut__c == 'Brouillon' && cmd.Compte__c != null) {
                compteIds.add(cmd.Compte__c);
            }
        }

        System.debug('Comptes concernés : ' + compteIds);

        // 2) Comptage des brouillons déjà en base par compte (via agrégation)
        Map<Id, Integer> brouillonsExistants = new Map<Id, Integer>();
        if (!compteIds.isEmpty()) {
            for (AggregateResult ar : [
                SELECT Compte__c compteId, COUNT(Id) total
                FROM Commande__c
                WHERE Statut__c = 'Brouillon' AND Compte__c IN :compteIds
                GROUP BY Compte__c
            ]) {
                Id compteId = (Id) ar.get('compteId');
                Integer total = (Integer) ar.get('total');
                brouillonsExistants.put(compteId, total);
                System.debug('Brouillons en base pour ' + compteId + ' : ' + total);
            }
        }

        // 3) Comptage des brouillons en mémoire dans cette transaction
        Map<Id, Integer> brouillonsDansTransaction = new Map<Id, Integer>();

        for (Commande__c cmd : commandes) {
            if (cmd.Statut__c == 'Brouillon' && cmd.Compte__c != null) {
                Id compteId = cmd.Compte__c;

                Integer dejaEnBase = brouillonsExistants.get(compteId) != null ? brouillonsExistants.get(compteId) : 0;
                Integer enMemoire  = brouillonsDansTransaction.get(compteId) != null ? brouillonsDansTransaction.get(compteId) : 0;

                System.debug('Vérification commande : compte=' + compteId + ', en base=' + dejaEnBase + ', en mémoire=' + enMemoire);

                // 4) Application de la règle "1 brouillon max par compte"
                if (dejaEnBase + enMemoire >= 1) {
                    System.debug('Erreur : commande refusée (déjà un brouillon existant)');
                    cmd.addError('Un client ne peut avoir qu\'une seule commande en brouillon.');
                } else {
                    // Autorisé : on réserve la "place" pour ce compte dans la transaction
                    brouillonsDansTransaction.put(compteId, enMemoire + 1);
                    System.debug(' Commande acceptée pour ce compte');
                }
            }
        }

        System.debug(' Fin beforeInsert');
    }

    /**
     * Événement : AFTER INSERT
     * Objectif  : Recalculer le montant pour toutes les commandes insérées
     *             au statut "Brouillon".
     *
     * Détails :
     *   - Identifie les commandes concernées (statut "Brouillon").
     *   - Appelle CalculMontant.calculerMontant(Id) pour chacune.
     *
     * @param commandes  Liste des enregistrements Commande__c insérés.
     */
    public static void afterInsert(List<Commande__c> commandes) {
        List<Id> commandeIds = new List<Id>();
        System.debug(' afterInsert déclenché');

        // Sélection des commandes en brouillon
        for (Commande__c cmd : commandes) {
            if (cmd.Statut__c == 'Brouillon') {
                commandeIds.add(cmd.Id);
            }
        }

        System.debug(' Commandes à recalculer : ' + commandeIds);

        // Recalcul unitaire du montant (le DML éventuel est géré par CalculMontant)
        if (!commandeIds.isEmpty()) {
            for (Id cmdId : commandeIds) {
                System.debug('↩ Recalcul du montant pour la commande : ' + cmdId);
                CalculMontant.calculerMontant(cmdId);
            }
        }
    }

    /**
     * Événement : AFTER UPDATE
     * Objectif  : Recalculer le montant si la quantité d’articles a changé
     *             ou si le statut de la commande devient "Brouillon".
     *
     * Conditions de recalcul :
     *   - Quantite_articles__c modifiée, OU
     *   - Passage de (statut != "Brouillon") à (statut == "Brouillon").
     *
     * @param newList  Liste des enregistrements Commande__c après mise à jour.
     * @param oldMap   État précédent des enregistrements (par Id).
     */
    public static void afterUpdate(List<Commande__c> newList, Map<Id, Commande__c> oldMap) {
        List<Id> commandeIds = new List<Id>();
        System.debug(' afterUpdate déclenché');

        for (Commande__c cmd : newList) {
            Commande__c oldCmd = oldMap.get(cmd.Id);

            Boolean quantiteModifiee      = cmd.Quantite_articles__c != oldCmd.Quantite_articles__c;
            Boolean statutRevenuBrouillon = oldCmd.Statut__c != 'Brouillon' && cmd.Statut__c == 'Brouillon';

            if (quantiteModifiee || statutRevenuBrouillon) {
                commandeIds.add(cmd.Id);
                System.debug(' Commande modifiée à recalculer : ' + cmd.Id);
            }
        }

        if (!commandeIds.isEmpty()) {
            for (Id cmdId : commandeIds) {
                System.debug('↩Recalcul du montant après update : ' + cmdId);
                CalculMontant.calculerMontant(cmdId);
            }
        }
    }

    /**
     * Méthode "bouchon" pour satisfaire une signature attendue par un autre code
     * (ex. OrderTrigger). Elle ne fait volontairement rien ; sa présence évite
     * une erreur de compilation lorsque la méthode est référencée.
     *
     * @param orders  Liste d’Order (non utilisée).
     */
    public static void validateCommandes(List<Order> orders) {
        // no-op : signature uniquement
    }

}
