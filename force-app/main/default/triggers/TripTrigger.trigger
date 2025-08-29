// Déclencheur (trigger) principal sur l'objet personnalisé Trip__c
trigger TripTrigger on Trip__c (
    before insert, before update,           // Avant l’insertion ou mise à jour d’un Trip
    after insert, after update,             // Après insertion ou mise à jour
    after delete, after undelete            // Après suppression ou restauration
) {
    // Gestion des événements BEFORE
    if (Trigger.isBefore) {
        if (Trigger.isInsert)
            TripTriggerHandler.onBeforeInsert(Trigger.new);      // ➤ Appel du handler pour insertion
        if (Trigger.isUpdate)
            TripTriggerHandler.onBeforeUpdate(Trigger.oldMap, Trigger.new); // ➤ Appel du handler pour mise à jour
    }

    // Gestion des événements AFTER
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
