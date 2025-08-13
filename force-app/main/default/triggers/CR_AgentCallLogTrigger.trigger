trigger CR_AgentCallLogTrigger on Agent_Call_Log__c ( after Insert,after update, after delete) {
    if(CR_TriggerControl.skipCR_AgentCallLogTrigger == true){
        return;
    }
    if (Trigger.isInsert) {
        if (CR_TriggerUtility.isTriggerActive('CR_AgentCallLogTrigger_handleInsert')) {
            CR_AgentCallLogTriggerHandler.handleInsert(Trigger.new);
        }
    }
      /*if (Trigger.isDelete) {
        if (CR_TriggerUtility.isTriggerActive('CR_AgentCallLogTrigger_handleDelete')) {
            CR_AgentCallLogTriggerHandler.handleDelete(Trigger.old);
        }
    }
   if (Trigger.isUpdate) {
        if (CR_TriggerUtility.isTriggerActive('CR_AgentCallLogTrigger_handleUpdate')) {
            CR_AgentCallLogTriggerHandler.handleUpdate(Trigger.new, Trigger.oldMap);
        }
    }*/

}