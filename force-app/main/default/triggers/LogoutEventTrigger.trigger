trigger LogoutEventTrigger on LogoutEventStream (after insert) {
    if(CR_TriggerControl.skipCR_LogoutEventTrigger == true){
        return;
    }
    if (CR_TriggerUtility.isTriggerActive('CR_LogoutEventTrigger')) {
        CR_LogoutEventTrigger_Handler.handlelogoutEvent(trigger.new);
    }
}