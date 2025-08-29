// Classe de gestion centralisée des déclencheurs (Trigger) pour l'objet Commande__c
public class CommandeTriggerHandler {

    // ➤ Méthode exécutée avant l’insertion d’un enregistrement Commande__c
    // Objectif : empêcher la création de plusieurs commandes en statut "Brouillon" pour un même compte
    public static void beforeInsert(List<Commande__c> commandes) {
        Set<Id> compteIds = new Set<Id>(); // Ensemble des comptes liés aux nouvelles commandes

        System.debug(' Début beforeInsert');

        // Étape 1 : Collecter les comptes associés aux commandes en statut "Brouillon"
        for (Commande__c cmd : commandes) {
            if (cmd.Statut__c == 'Brouillon' && cmd.Compte__c != null) {
                compteIds.add(cmd.Compte__c);
            }
        }

        System.debug('Comptes concernés : ' + compteIds);

        // Étape 2 : Interroger la base pour vérifier s’il existe déjà une commande "Brouillon" par compte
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
                brouillonsExistants.put(compteId, total); // Stocke le total de brouillons déjà existants
                System.debug('Brouillons en base pour ' + compteId + ' : ' + total);
            }
        }

        // Étape 3 : Comptabilise aussi les brouillons présents dans cette même transaction (mémoire)
        Map<Id, Integer> brouillonsDansTransaction = new Map<Id, Integer>();

        for (Commande__c cmd : commandes) {
            if (cmd.Statut__c == 'Brouillon' && cmd.Compte__c != null) {
                Id compteId = cmd.Compte__c;

                // Récupère le nombre de brouillons déjà en base et dans cette transaction
                Integer dejaEnBase = brouillonsExistants.get(compteId) != null ? brouillonsExistants.get(compteId) : 0;
                Integer enMemoire = brouillonsDansTransaction.get(compteId) != null ? brouillonsDansTransaction.get(compteId) : 0;

                System.debug('Vérification commande : compte=' + compteId + ', en base=' + dejaEnBase + ', en mémoire=' + enMemoire);

                // Si déjà 1 brouillon, on bloque la création
                if (dejaEnBase + enMemoire >= 1) {
                    System.debug('Erreur : commande refusée (déjà un brouillon existant)');
                    cmd.addError('Un client ne peut avoir qu\'une seule commande en brouillon.');
                } else {
                    // Sinon, on autorise et on incrémente le compteur
                    brouillonsDansTransaction.put(compteId, enMemoire + 1);
                    System.debug(' Commande acceptée pour ce compte');
                }
            }
        }

        System.debug(' Fin beforeInsert');
    }

    // ➤ Méthode exécutée après l’insertion d’une commande
    // Objectif : lancer un recalcul du montant pour toutes les commandes en "Brouillon"
    public static void afterInsert(List<Commande__c> commandes) {
        List<Id> commandeIds = new List<Id>();
        System.debug(' afterInsert déclenché');

        // Sélectionner les commandes insérées en brouillon
        for (Commande__c cmd : commandes) {
            if (cmd.Statut__c == 'Brouillon') {
                commandeIds.add(cmd.Id);
            }
        }

        System.debug(' Commandes à recalculer : ' + commandeIds);

        // Appelle la méthode de calcul pour chaque commande
        if (!commandeIds.isEmpty()) {
            for (Id cmdId : commandeIds) {
                System.debug('↩ Recalcul du montant pour la commande : ' + cmdId);
                CalculMontant.calculerMontant(cmdId);
            }
        }
    }

    // ➤ Méthode exécutée après la mise à jour d'une commande
    // Objectif : recalculer le montant si la quantité d’articles change ou si le statut devient "Brouillon"
    public static void afterUpdate(List<Commande__c> newList, Map<Id, Commande__c> oldMap) {
        List<Id> commandeIds = new List<Id>();
        System.debug(' afterUpdate déclenché');

        for (Commande__c cmd : newList) {
            Commande__c oldCmd = oldMap.get(cmd.Id);

            // Vérifie si la quantité a été modifiée
            Boolean quantiteModifiee = cmd.Quantite_articles__c != oldCmd.Quantite_articles__c;
            // Vérifie si le statut est passé à "Brouillon"
            Boolean statutRevenuBrouillon = oldCmd.Statut__c != 'Brouillon' && cmd.Statut__c == 'Brouillon';

            // Si une des deux conditions est vraie, on recalcule
            if (quantiteModifiee || statutRevenuBrouillon) {
                commandeIds.add(cmd.Id);
                System.debug(' Commande modifiée à recalculer : ' + cmd.Id);
            }
        }

        // Appel au recalcul si nécessaire
        if (!commandeIds.isEmpty()) {
            for (Id cmdId : commandeIds) {
                System.debug('↩Recalcul du montant après update : ' + cmdId);
                CalculMontant.calculerMontant(cmdId);
            }
        }
    }

    // ➤ Méthode vide pour satisfaire la signature attendue par OrderTrigger
    // Elle ne fait rien mais permet de compiler sans erreur
    public static void validateCommandes(List<Order> orders) {
        // no-op : on ne fait rien, c'est juste pour que la signature existe
    }

}
