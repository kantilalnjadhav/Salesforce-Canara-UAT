trigger CR_EmailMessageTrigger on EmailMessage (after insert) {
    if(CR_TriggerControl.skipCR_EmailMessageTrigger==true){
			return;
		}
    if (trigger.isAfter && trigger.isInsert){
    	if (CR_TriggerUtility.isTriggerActive('CR_EmailMessageTrigger_AfterInsert')) {
        	CR_EmailMessageTriggerHandler.handleEmailMessages(Trigger.new);
       
    	}
        // NEW: Call separate Primary Email logic
            if(CR_TriggerUtility.isTriggerActive('CR_EmailMessageTrigger_SetPrimaryEmail')){
                CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(Trigger.new);
            }
    }
}