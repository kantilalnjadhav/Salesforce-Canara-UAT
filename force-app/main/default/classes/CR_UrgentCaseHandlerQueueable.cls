public class CR_UrgentCaseHandlerQueueable implements Queueable, Database.AllowsCallouts {
    private List<Id> caseIds;
    private Boolean isInsert;
    private Boolean isUpdate;
	
    public CR_UrgentCaseHandlerQueueable(List<Id> caseIds, Boolean isInsert, Boolean isUpdate) {
        this.caseIds = caseIds;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        System.debug('In Queueable');
        System.debug('In Queueable :'+caseIds);
    }

    public void execute(QueueableContext context) {
        // Query all required fields for your handler
        List<Case> cases = [SELECT Id, Subject, Description, Zone__c, CaseNumber FROM Case WHERE Id IN :caseIds];
        System.debug('Cases: '+cases);
        // Call your existing handler logic
        CR_UrgentCaseHandler.run(cases, null, isInsert, isUpdate);
    }
}