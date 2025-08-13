trigger CR_CallLogTrigger on CR_Call_Log__c (before insert) {
    if(CR_TriggerControl.skipCR_CallLogTrigger == true){
        return;
    }
    if (Trigger.isBefore && Trigger.isInsert) {
            CR_CallLogTriggerHandler.handleInsert(Trigger.new);
    }
}