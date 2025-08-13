trigger CR_InternalSpecialistTrigger on CR_Internal_Specialist__c (after insert, after update, before update) {
    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            if (CR_TriggerUtility.isTriggerActive('CR_InternalSpecialistHandler_handleNewSpecialist')) {
            	CR_InternalSpecialistHandler.handleNewSpecialist(Trigger.new);
        	}
        }
        if (Trigger.isUpdate) {
            if (CR_TriggerUtility.isTriggerActive('CR_InternalSpecialistHandler_handleStatusChange')) {
            	CR_InternalSpecialistHandler.handleStatusChange(Trigger.new, Trigger.oldMap);
            }
            
            if (CR_TriggerUtility.isTriggerActive('CR_InternalSpecialistHandler_notifyOnCommentUpdate')) {
                CR_InternalSpecialistHandler.notifyOnCommentUpdate(Trigger.new, Trigger.oldMap);
                CR_InternalSpecialistHandler.notifyOnAgentCommentUpdate(Trigger.new, Trigger.oldMap);
            }
        }
        
    }/*else{
        if (CR_TriggerUtility.isTriggerActive('CR_InternalSpecialistHandler_updateStatusOnComment')) {
            CR_InternalSpecialistHandler.updateStatusOnComment(Trigger.new, Trigger.oldMap);
        }
    }*/
}