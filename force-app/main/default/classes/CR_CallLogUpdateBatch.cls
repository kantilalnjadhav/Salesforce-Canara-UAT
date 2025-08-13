public class CR_CallLogUpdateBatch implements Database.Batchable<sObject>, Schedulable {
    
    public Boolean lastModified = true;
    
    // Default constructor for backward compatibility
    public CR_CallLogUpdateBatch() {
        this(true);
    }
    
    // Constructor with lastModified parameter
    public CR_CallLogUpdateBatch(Boolean lastModified) {
        this.lastModified = lastModified;
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC) {
        DateTime datetimeNow = System.now();
        if (lastModified) {
            datetimeNow = System.now().addHours(-1);
        }
        if (Test.isRunningTest()) {
            datetimeNow = System.now().addHours(1);
        }
        
        String baseQuery = 'SELECT Id, Trunk_View_Status__c, Call_Type__c,Talk_Time__c,Call_Answered__c,CallStartTime__c FROM CR_Call_Log__c ' +
            'WHERE ((Trunk_View_Status__c = \'RESERVE\' OR (Trunk_View_Status__c != null AND Trunk_View_Status__c != \'END\')) ' +
            ' OR ( Call_Type__c =\'Missed Call\' AND Call_Answered__c =true)) '+
            'AND LastModifiedDate <= :datetimeNow  order by CallStartTime__c desc';
        
        System.debug('baseQuery::' + baseQuery);
        return Database.getQueryLocator(baseQuery);
    }
    
    public void execute(Database.BatchableContext BC, List<CR_Call_Log__c> scope) {
        List<CR_Call_Log__c> recordToUpdate = new List<CR_Call_Log__c>();
        try {
            for (CR_Call_Log__c callLog : scope) {
                if (callLog.Trunk_View_Status__c == 'RESERVE' &&  callLog.Call_Type__c != 'IVR') {
                    callLog.Call_Type__c = 'IVR';
                    System.debug('Updated Call Log ID: ' + callLog.Id + ' - Set Call_Type__c to IVR');
                }
                
                if (callLog.Trunk_View_Status__c != null && callLog.Trunk_View_Status__c != 'END' && callLog.Trunk_View_Status__c != 'RESERVE') {
                    callLog.Trunk_View_Status__c = 'END';
                }
                if(callLog.Call_Type__c == 'Missed Call' && callLog.Call_Answered__c == true && callLog.Talk_Time__c > 0){
                    callLog.Call_Type__c = 'Incoming Call';
                    
                }
                recordToUpdate.add(callLog);
            }
            
            if (!recordToUpdate.isEmpty()) {
                update recordToUpdate;
            }
        } catch (Exception e) {
            System.debug('Batch execution error: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    public void finish(Database.BatchableContext BC) {
        System.debug('Batch job executed');
        try {
            // Call the Queueable job after batch completes
            CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
            System.enqueueJob(queueableJob);
            
            System.debug('Queueable job enqueued successfully');
        } catch (Exception e) {
            System.debug('Error enqueueing Queueable job: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    public void execute(SchedulableContext sc) {
        CR_CallLogUpdateBatch batchJob = new CR_CallLogUpdateBatch();
        Database.executeBatch(batchJob, 200);
    }
}




/*public class CR_CallLogUpdateBatch implements Database.Batchable<sObject>,Schedulable{
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        return Database.getQueryLocator([SELECT Id,Trunk_View_Status__c,Call_Type__c FROM CR_Call_Log__c Where (Trunk_View_Status__c = 'RESERVE' OR (Trunk_View_Status__c != null AND Trunk_View_Status__c != 'END'))]);
        
   }
    public void execute(Database.BatchableContext BC, List<CR_Call_Log__c> scope){
        List<CR_Call_Log__c> recordToUpdate = new List<CR_Call_Log__c>();
        try{
            for(CR_Call_Log__c callLog: scope){
                if(callLog.Trunk_View_Status__c == 'RESERVE'){
                    callLog.Call_Type__c = 'IVR';
                    System.debug('Updated Call Log ID: ' + callLog.Id + ' - Set Call_Type__c to IVR');
                }
                
                if(callLog.Trunk_View_Status__c != null && callLog.Trunk_View_Status__c != 'END'){
                    callLog.Trunk_View_Status__c = 'END';
                }
                recordToUpdate.add(callLog);
                
            }
            if(!recordToUpdate.isEmpty()){
                update recordToUpdate;
            }
            
        }
        catch(Exception e){
            System.debug('Batch execution error: ' + e.getMessage()+e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
            
        }
    }
    public void finish(Database.BatchableContext BC){
        System.debug('Batch job executed');
        
    }
    
    public void execute(SchedulableContext sc){
        CR_CallLogUpdateBatch batchJob = new CR_CallLogUpdateBatch();
        Database.executeBatch(batchJob, 200);
        
    }

}*/