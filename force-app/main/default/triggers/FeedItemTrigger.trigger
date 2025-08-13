trigger FeedItemTrigger on FeedItem (after insert) {
    if (Trigger.isAfter && Trigger.isInsert) {
        if (CR_TriggerUtility.isTriggerActive('FeedItemTrigger_createCRSpecialistOnMention')) {
			CR_FeedItemHandler.createCRSpecialistOnMention(Trigger.new); 
        }
    }
}