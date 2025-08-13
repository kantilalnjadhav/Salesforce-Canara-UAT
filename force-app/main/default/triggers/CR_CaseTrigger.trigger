trigger CR_CaseTrigger on Case (before insert, after insert, before update, after update, after delete) {
    if (trigger.isBefore && trigger.isInsert) {
        if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_handleCasesFromEmail')) {
            CR_CaseTriggerHandler.handleCasesFromEmail(Trigger.new); 
        }
        /*if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_CR_TAT_FieldsUpdate')) {
        	CR_CaseTriggerHandler.updateTATField(Trigger.new, null); 
    	}*/
    }
    if (Trigger.isAfter && Trigger.isInsert) {
       if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_UrgentCaseHandler')) {
        CR_CaseTriggerHandler.handleUrgentCase(Trigger.new, Trigger.isInsert, Trigger.isUpdate);
       }
      
   }

    
    if (trigger.isAfter && trigger.isUpdate) {
         if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_SendEmailToNewCaseOwner')) {
            CR_CaseTriggerHandler.sendEmailToNewCaseOwner(Trigger.new, Trigger.oldMap);
        }
        /*if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_SendEmailToInternalSpecia')) {
            CR_CaseTriggerHandler.sendEmailToInternalSpecialist(Trigger.new, Trigger.oldMap);
        }*/
        if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_HandleClosedCase')) {
            CR_CaseTriggerHandler.handleClosedCase(Trigger.newMap, Trigger.oldMap);
        }
        
        //CR_CaseTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
       // if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_CR_UrgentCaseHandler')) {
            //CR_CaseTriggerHandler.handleUrgentCase(Trigger.new, Trigger.isInsert, Trigger.isUpdate);
       // }
    
    }
    if (trigger.isBefore && trigger.isUpdate) {
    	/*if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_CR_TAT_FieldsUpdate')) {
        	CR_CaseTriggerHandler.updateTATField(Trigger.new, Trigger.oldMap);
    	}*/
        	if (CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_CR_Aging_FieldsUpdate')) {
        	CR_CaseTriggerHandler.handleAgingOfClosedcase(Trigger.new, Trigger.oldMap);
    	}
	}
}