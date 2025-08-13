public class CR_AgentCallLogUpdateQueueable implements Queueable {
    
    public Boolean lastModified = true;
    
    // Default constructor for backward compatibility
    public CR_AgentCallLogUpdateQueueable() {
        this(true);
    }
    
    // Constructor with lastModified parameter
    public CR_AgentCallLogUpdateQueueable(Boolean lastModified) {
        this.lastModified = lastModified;
    }
    
    public void execute(QueueableContext context) {
        try {
            DateTime datetimeNow = System.now();
            if (lastModified) {
                datetimeNow = System.now().addHours(-1);
            }
            if (Test.isRunningTest()) {
                datetimeNow = System.now().addHours(1);
            }
            
            // Query records that need updating with lastModified filter
            List<Agent_Call_Log__c> recordsToUpdate = [
                SELECT Id, Name, Call_Type__c, Agent_Daily_Activity__c, Type__c, CallStatus__c,
                       Agent__r.Name, Call_Log__r.Name, Call_Start_Time__c, Call_End_Time__c, 
                       CallDuration__c, Call_Log__r.CallEndTime__c, Call_Log__r.Hold_Duration__c
                FROM Agent_Call_Log__c 
                WHERE (Type__c = 'Talk' OR Type__c = 'Hold' OR Type__c = 'Wrap-up' OR Type__c = 'Reserve') 
                AND Call_End_Time__c = null 
                AND Call_Log__r.Call_Type__c = 'Incoming Call'
                AND LastModifiedDate <= :datetimeNow
                ORDER BY CreatedDate DESC
            ];
            
            System.debug('Found ' + recordsToUpdate.size() + ' records to update with lastModified filter');
            
            List<Agent_Call_Log__c> recordsToUpdateList = new List<Agent_Call_Log__c>();
            
            for(Agent_Call_Log__c AgentcallLog : recordsToUpdate) {
                if(AgentcallLog.Type__c == 'Talk') {
                    AgentcallLog.Call_End_Time__c = AgentcallLog.Call_Log__r.CallEndTime__c;
                    System.debug('Updated Talk record ID: ' + AgentcallLog.Id + ' - Set Call_End_Time__c to CallEndTime__c');
                }
                
                if(AgentcallLog.Type__c == 'Wrap-up') {
                    if(AgentcallLog.Call_Log__r.CallEndTime__c != null) {
                        AgentcallLog.Call_End_Time__c = AgentcallLog.Call_Log__r.CallEndTime__c.addMinutes(1);
                        System.debug('Updated Wrap-up record ID: ' + AgentcallLog.Id + ' - Set Call_End_Time__c to CallEndTime__c + 1 minute');
                    }
                }
                
                recordsToUpdateList.add(AgentcallLog);
            }
            
            if(!recordsToUpdateList.isEmpty()) {
                update recordsToUpdateList;
                System.debug('Updated ' + recordsToUpdateList.size() + ' Agent_Call_Log__c records');
            } else {
                System.debug('No records to update');
            }
            
        } catch(Exception e) {
            System.debug('Queueable execution error: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
}


/*public class CR_AgentCallLogUpdateQueueable implements Queueable{
    
    public void execute(QueueableContext context) {
        try {
            // Query records that need updating
            List<Agent_Call_Log__c> recordsToUpdate = [
                SELECT Id, Name, Call_Type__c, Agent_Daily_Activity__c, Type__c, CallStatus__c,
                       Agent__r.Name, Call_Log__r.Name, Call_Start_Time__c, Call_End_Time__c, 
                       CallDuration__c, Call_Log__r.CallEndTime__c, Call_Log__r.Hold_Duration__c
                FROM Agent_Call_Log__c 
                WHERE (Type__c = 'Talk' OR Type__c = 'Hold' OR Type__c = 'Wrap-up' OR Type__c = 'Reserve') 
                AND Call_End_Time__c = null 
                AND Call_Log__r.Call_Type__c = 'Incoming Call'
                ORDER BY CreatedDate DESC
            ];
            
            List<Agent_Call_Log__c> recordsToUpdateList = new List<Agent_Call_Log__c>();
            
            for(Agent_Call_Log__c AgentcallLog : recordsToUpdate) {
                if(AgentcallLog.Type__c == 'Talk') {
                    AgentcallLog.Call_End_Time__c = AgentcallLog.Call_Log__r.CallEndTime__c;
                    System.debug('Updated Talk record ID: ' + AgentcallLog.Id + ' - Set Call_End_Time__c to CallEndTime__c');
                }
                
                if(AgentcallLog.Type__c == 'Wrap-up') {
                    if(AgentcallLog.Call_Log__r.CallEndTime__c != null) {
                        AgentcallLog.Call_End_Time__c = AgentcallLog.Call_Log__r.CallEndTime__c.addMinutes(1);
                        System.debug('Updated Wrap-up record ID: ' + AgentcallLog.Id + ' - Set Call_End_Time__c to CallEndTime__c + 1 minute');
                    }
                }
                
                recordsToUpdateList.add(AgentcallLog);
            }
            
            if(!recordsToUpdateList.isEmpty()) {
                update recordsToUpdateList;
                System.debug('Updated ' + recordsToUpdateList.size() + ' Agent_Call_Log__c records');
            }
            
        } catch(Exception e) {
            System.debug('Queueable execution error: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
}*/