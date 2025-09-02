/**
 * 
 * Trigger : TripTrigger
 * Rôle    : Déléguer toute la logique métier des événements de l’objet Trip__c
 *           à la classe TripTriggerHandler afin de garder un trigger fin, lisible
 *           et testable (pattern “one trigger per object” + handler centralisé).
 *
 * Événements gérés :
 *   • before insert / before update   → validations & préparations
 *   • after  insert / after  update  → post-traitements (rollup, enqueues…)
 *   • after  delete / after undelete → nettoyage / réintégration
 *
 * Principes de conception :
 *   • Aucune logique métier ici : le trigger ne fait qu’appeler le handler.
 *   • Bulk-safety : on passe Trigger.new / old / maps directement au handler.
 *   • Testabilité : les tests ciblent le handler, le trigger reste stable.
 *
 * Dépendances :
 *   • TripTriggerHandler (méthodes : onBeforeInsert, onBeforeUpdate,
 *     onAfterChange, onAfterDelete)
 * 
 */
// Déclencheur (trigger) principal sur l'objet personnalisé Trip__c
trigger TripTrigger on Trip__c (
    before insert, before update,           // Avant l’insertion ou mise à jour d’un Trip
    after insert, after update,             // Après insertion ou mise à jour
    after delete, after undelete            // Après suppression ou restauration
) {
    //
    // Gestion des événements BEFORE
    // 
    if (Trigger.isBefore) {
        if (Trigger.isInsert)
            TripTriggerHandler.onBeforeInsert(Trigger.new);      // ➤ Appel du handler pour insertion
        if (Trigger.isUpdate)
            TripTriggerHandler.onBeforeUpdate(Trigger.oldMap, Trigger.new); // ➤ Appel du handler pour mise à jour
    }

    // 
    // Gestion des événements AFTER
    // 
    if (Trigger.isAfter) {
        if (Trigger.isInsert)
            TripTriggerHandler.onAfterChange(Trigger.new, null); // ➤ Gestion après insertion
        if (Trigger.isUpdate)
            TripTriggerHandler.onAfterChange(Trigger.new, Trigger.oldMap); // ➤ Gestion après mise à jour
        if (Trigger.isDelete)
            TripTriggerHandler.onAfterDelete(Trigger.old);       // ➤ Gestion après suppression
        if (Trigger.isUndelete)
            TripTriggerHandler.onAfterChange(Trigger.new, null); // ➤ Gestion après restauration
    }
}
