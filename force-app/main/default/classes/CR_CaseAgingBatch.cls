public class CR_CaseAgingBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext BC) {
		DateTime oneHourAgo = DateTime.now().addMinutes(-60);
    
        String query = 'SELECT Id, CreatedDate, Status, ParentId, OwnerId, CR_Resolution_Type__c, ' +
                       'CR_Aging_In_Days__c, CR_Aging_In_Days_TAT__c, Aging_In_Minute__c, ' +
                       'Aging__c, ClosedDate, RecordType.Name, CR_Reopened__c ' +
                       'FROM Case ' +
                       'WHERE (ClosedDate = null OR ClosedDate >= :oneHourAgo) ' +
                       'AND CR_Reopened__c = false';
        return Database.getQueryLocator(query);
}
    

    public void execute(Database.BatchableContext BC, List<Case> caseList) {
       CR_calculateCaseAge.calculateCaseAge(caseList);
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Case Aging Batch Job Completed');
    }

   
}