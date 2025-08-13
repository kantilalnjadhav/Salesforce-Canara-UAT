public class CR_updateAgentStatus_Queueable implements Queueable, Database.AllowsCallouts {
    public void execute(QueueableContext context) {
        try {
            Date today = Date.today();
            Datetime now = System.now();
            Time currentTime = System.now().time();
            Time sixThirtyPM = Time.newInstance(18, 30, 0, 0); // 6:30 PM
            
            // Get Users with CTI_Port__c
            List<User> users = [SELECT Id, Name, CTI_Port__c FROM User WHERE CTI_Port__c != null];
            Set<Id> userIds = new Set<Id>(new Map<Id, User>(users).keySet());
            System.debug('userIds:'+userIds);
            // Get latest status logs
            Map<Id, Agent_Call_Log__c> latestLogs = new Map<Id, Agent_Call_Log__c>();
            for (Agent_Call_Log__c log : [
                SELECT Id, Agent__c, Type__c, Call_Start_Time__c, Agent_Daily_Activity__c
                FROM Agent_Call_Log__c
                WHERE Agent__c IN :userIds
                AND Agent_Daily_Activity__r.Date__c = :today
                AND Type__c !=  'Offline'
                AND Call_End_Time__c = null
                ORDER BY CreatedDate DESC
            ]) {
                if (!latestLogs.containsKey(log.Agent__c)) {
                    if(log.Type__c == 'Available' || log.Type__c == 'Outbound' 
                       || log.Type__c == 'Short Break - Morning' || log.Type__c == 'Short Break - Evening' || log.Type__c == 'Break' || log.Type__c == 'Busy' ){
                       latestLogs.put(log.Agent__c, log);
                    	System.debug('Logs:'+log.Agent__c+' : '+log); 
                    }                 
                }
            }
            System.debug('latestLogs:'+latestLogs);
            List<Agent_Call_Log__c> logsToUpdate = new List<Agent_Call_Log__c>();
            List<Agent_Call_Log__c> logsToInsert = new List<Agent_Call_Log__c>();
            List<AgentStatusInfo> agentsToCheck = new List<AgentStatusInfo>();
            // ('Available', 'Outbound', 'Short Break - Morning', 'Short Break - Evening', 'Break')
             System.debug('currentTime:'+currentTime);
            for (User user : users) {
                Agent_Call_Log__c log = latestLogs.get(user.Id);
                if (log != null) {
                    Long minutesInStatus = (now.getTime() - log.Call_Start_Time__c.getTime()) / (60 * 1000);
                     System.debug('minutesInStatus:'+minutesInStatus);
                   
                    if (minutesInStatus >= 60 || (currentTime >= sixThirtyPM) ) {
                        log.Call_End_Time__c = now;
                        logsToUpdate.add(log);
                        Agent_Call_Log__c agentLog = createOfflineLog(user.Id, log.Agent_Daily_Activity__c);
                        logsToInsert.add(agentLog);
                        // Call status update API
                        CR_SoftPhoneCallLogs.callAgentStatusAPI('0', user.CTI_Port__c, '26');
                        
                        
                        // --- SESSION OUT LOGIC ---  25/07/2025
   	 try {
        List<AuthSession> sessions = [
            SELECT Id FROM AuthSession WHERE UsersId = :user.Id AND SessionType != 'ApiOnly' AND ParentId = null
        ];
        if (!sessions.isEmpty()) {
            delete sessions;
            System.debug('Session(s) deleted for user: ' + user.Id);
        }
    } catch (Exception sessionEx) {
        System.debug('Error deleting session for user ' + user.Id + ': ' + sessionEx.getMessage());
    }
                        
                        //agentsToCheck.add(new AgentStatusInfo(user.Id, user.CTI_Port__c, log.Agent_Daily_Activity__c));
                    }
                }
            }
            
            System.debug('logsToUpdate:'+logsToUpdate);
            if (!logsToUpdate.isEmpty()) {
                update logsToUpdate;
                System.debug('Updated ' + logsToUpdate.size() + ' agent status logs.');
            }
            System.debug('logsToInsert:'+logsToInsert);
            if (!logsToInsert.isEmpty()) {
                Insert logsToInsert;
                System.debug('Inserted ' + logsToInsert.size() + ' agent status logs.');
            }
            System.debug('agentsToCheck:'+agentsToCheck);
            /*if (!agentsToCheck.isEmpty()) {
System.enqueueJob(new CR_checkAgentLogoffStatus_Queueable(agentsToCheck));
System.debug('Enqueued agent logoff verification job for ' + agentsToCheck.size() + ' agents.');
}*/
            
        } catch (Exception ex) {
            System.debug('Error in CR_updateAgentStatus_Queueable: ' + ex.getMessage());
            System.debug(ex.getStackTraceString());
             CR_HandleCustomException.LogException(ex, null);
        }
    }
    
    public class AgentStatusInfo {
        @AuraEnabled public String userId;
        @AuraEnabled public String portId;
        @AuraEnabled public String agentActivityId;
        
        public AgentStatusInfo(String userId, String portId, String agentActivityId) {
            this.userId = userId;
            this.portId = portId;
            this.agentActivityId = agentActivityId;
        }
    }
    public static Agent_Call_Log__c createOfflineLog(Id userId, Id  agentActivity ) {
        Agent_Call_Log__c log = new Agent_Call_Log__c();
        log.Type__c = 'Offline';
        log.Agent__c = userId;
        log.Agent_Daily_Activity__c = agentActivity;
        log.Call_Start_Time__c = System.now();
        log.Call_End_Time__c = System.now().addMinutes(+5);
        return log;
    }
}