trigger CR_UserCTIServiceTrigger on User (after update) {
    if (Trigger.isAfter && Trigger.isUpdate) {
        if (CR_TriggerUtility.isTriggerActive('CR_UserCTIServiceTrigger')) {
           // CR_UserCTIserviceHandler.handleServiceChange(Trigger.new, Trigger.oldMap);
        }
    }
}