trigger CR_Branch_Report_MasterTrigger on CR_Branch_Report_Master__c (after update) {
     if(CR_TriggerControl.skipCR_EmailMessageTrigger==true){
			return;
		}
    if (Trigger.isAfter && Trigger.isUpdate) {
        CR_Branch_Report_MasterHandler.processNotifications(Trigger.new, Trigger.oldMap);
    }

}