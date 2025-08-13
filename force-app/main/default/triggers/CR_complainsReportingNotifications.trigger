trigger CR_complainsReportingNotifications on CR_Complaince_Reporting__c (after update) {
    CR_ComplainsReportingHandler.processNotifications(Trigger.new, Trigger.oldMap);
}