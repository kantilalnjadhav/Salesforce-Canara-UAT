global class CR_CalculateCallLogTimeBatch implements Database.Batchable<SObject>, Schedulable {
    public String whereCondition = '';
    public Boolean lastModified = true;
    public CR_CalculateCallLogTimeBatch(String whereCondition,Boolean lastModified) {
        this.whereCondition = whereCondition;
        this.lastModified = lastModified;
    }
    global Database.QueryLocator start(Database.BatchableContext bc) {
        DateTime datetimeNow = System.now();
        if(lastModified){
            datetimeNow = System.now().addHours(-1);
        }
        if(Test.isRunningTest()){
            datetimeNow = System.now().addHours(1);
        }
        if (String.isNotBlank(whereCondition)) {
            whereCondition = whereCondition + ' AND LastModifiedDate <= :datetimeNow';
            whereCondition = ' WHERE ' + whereCondition;
        } else {
            whereCondition = ' WHERE LastModifiedDate <= :datetimeNow';
        }
        
        System.debug('whereCondition::' + whereCondition);
        
        String baseQuery = 'SELECT Id, Name, Agent__c, Agent__r.Name, Contact__r.Name, Type__c, CreatedDate, CallStartTime__c, ' +
            'Call_Answered__c, Answered_within_20_Seconds__c, Call_Type__c, Call_Number__c, IVR_Enquiry__c,callEndTime__c, ' +
            'DNI__c, CLI__c, IVR_Language__c, Caller_Type__c, CSAT_Score__c, Ring_Time__c, Call_Center_Line__c,IVRCallRingTime__c,IVRCallAnsweredTime__c, ' +
            'Talk_Time__c, Hold_Time__c, Wrap_Time__c, Menu_Traversal__c ' +
            'FROM CR_Call_Log__c ' + whereCondition + ' ORDER BY CreatedDate DESC';
        
        System.debug('baseQuery::' + baseQuery);
        return Database.getQueryLocator(baseQuery);
    }
    
    
    global void execute(Database.BatchableContext bc, List<CR_Call_Log__c> callLogList) {
        try {
            System.debug(':::::CR_CalculateCallLogTimeBatch::::::');
            
            // Get the Ids of the Call Logs in the current batch
            Set<Id> callLogIds = new Set<Id>();
            for (CR_Call_Log__c log : callLogList) {
                callLogIds.add(log.Id);
            }
            
            // Query Agent_Call_Log__c records related to the current batch of Call Logs
            List<Agent_Call_Log__c> agentCallLogList = [
                SELECT Id, Name, Call_Type__c, Agent_Daily_Activity__c, Type__c, CallStatus__c,
                Agent__r.Name, Call_Log__r.Name, Call_Start_Time__c, Call_End_Time__c, CallDuration__c
                FROM Agent_Call_Log__c 
                WHERE Call_Log__c IN :callLogIds and Call_End_Time__c!= null
                ORDER BY CreatedDate DESC
            ];
            
            // Map to group Agent_Call_Log__c records by Call_Log__c
            Map<Id, List<Agent_Call_Log__c>> callLogAgentCallLogMap = new Map<Id, List<Agent_Call_Log__c>>();
            
            for (Agent_Call_Log__c acl : agentCallLogList) {
                if (callLogAgentCallLogMap.containsKey(acl.Call_Log__c)) {
                    callLogAgentCallLogMap.get(acl.Call_Log__c).add(acl);
                } else {
                    callLogAgentCallLogMap.put(acl.Call_Log__c, new List<Agent_Call_Log__c>{ acl });
                }
            }
            List<CR_Call_Log__c> callLogsToUpdate = new List<CR_Call_Log__c>();
            for (CR_Call_Log__c callLog : callLogList) {
                if (callLogAgentCallLogMap.containsKey(callLog.Id)) {
                    callLog.Wrap_Time__c = 0;
                    callLog.Hold_Time__c = 0;
                    callLog.Talk_Time__c = 0;
                    callLog.Ring_Time__c = 0;
                    
                    for(Agent_Call_Log__c acl : callLogAgentCallLogMap.get(callLog.Id)){
                        Integer seconds = convertToSeconds(acl.CallDuration__c);
                        if (seconds <= 0) continue;
                        switch on acl.Type__c {
                            when 'Wrap-up' {
                                callLog.Wrap_Time__c = (callLog.Wrap_Time__c ?? 0) + seconds;
                            }
                            when 'Hold' {
                                callLog.Hold_Time__c = (callLog.Hold_Time__c ?? 0) + seconds;
                            }
                            when 'Talk' { 
                                callLog.Talk_Time__c = (callLog.Talk_Time__c ?? 0) + seconds;
                            }
                            when 'Reserve','Dial' { 
                                callLog.Ring_Time__c = (callLog.Ring_Time__c ?? 0) + seconds;
                            }
                            when else {
                                // Unhandled types can be logged if needed
                            }
                        }  
                    }
                    if(callLog.IVRCallRingTime__c != null && callLog.IVRCallAnsweredTime__c != null){
                        Long durationInSeconds = (callLog.IVRCallAnsweredTime__c.getTime() - callLog.IVRCallRingTime__c.getTime()) / 1000;
                        // Check if duration is within 20 seconds
                        callLog.Answered_within_20_seconds__c = durationInSeconds <= 20;
                        callLog.Ring_Time__c = durationInSeconds;
                    }
                    if(callLog.Call_Type__c =='Missed Call' && callLog.IVRCallRingTime__c != null && callLog.callEndTime__c != null){
                         Long durationInSeconds = (callLog.callEndTime__c.getTime() - callLog.IVRCallRingTime__c.getTime()) / 1000;
                        callLog.Ring_Time__c = durationInSeconds;
                    }
                    if(callLog.Hold_Time__c == 0 && callLog.callEndTime__c != null && callLog.IVRCallAnsweredTime__c != null){
                        Long durationInSeconds = (callLog.callEndTime__c.getTime() - callLog.IVRCallAnsweredTime__c.getTime()) / 1000;
                        callLog.Talk_Time__c = durationInSeconds;
                    }
                    if(callLog.Call_Answered__c && callLog.Ring_Time__c  <= 20 &&  callLog.Ring_Time__c> 0){
                        callLog.Answered_within_20_seconds__c = true;
                    }
                    callLogsToUpdate.Add(callLog);
                }
            }
            if (!callLogsToUpdate.isEmpty()) {
                update callLogsToUpdate;
            }
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    
    global void finish(Database.BatchableContext bc) {
        System.debug('Batch execution completed');
    }
    private static Integer convertToSeconds(String timeStr) {
        if (String.isBlank(timeStr)) return 0;
        List<String> parts = timeStr.split(':');
        if (parts.size() != 3) return 0;
        return (parts[0].isNumeric() ? Integer.valueOf(parts[0]) : 0) * 3600 +
            (parts[1].isNumeric() ? Integer.valueOf(parts[1]) : 0) * 60 +
            (parts[2].isNumeric() ? Integer.valueOf(parts[2]) : 0);
    }
    public void execute(SchedulableContext sc) {
         Database.executeBatch(new CR_CalculateCallLogTimeBatch(' CallStartTime__c = TODAY ',true), 500);
    }
}