public class CR_LogoutEventTrigger_Handler {
    public static void handleLogoutEvent(List<LogoutEventStream> logoutEvents) {
        if (logoutEvents == null || logoutEvents.isEmpty()) return;
        
        DateTime dateNow = System.now();
        Date dateToday = dateNow.date();
        
        // Collect user IDs from the event list
        Set<Id> userIds = new Set<Id>();
        for (LogoutEventStream event : logoutEvents) {
            if (event.UserId != null) {
                userIds.add(event.UserId);
            }
        }
        
        if (userIds.isEmpty()) return;
        
        // Get user details with CTI_Port__c populated
        Map<Id, User> userMap = new Map<Id, User>(
            [SELECT Id, CTI_Port__c FROM User WHERE Id IN :userIds AND CTI_Port__c != null]
        );
        system.debug('userMap'+userMap);
        if (userMap.isEmpty()) return;
        
        // Get latest Agent_Call_Log__c per user for today
        List<Agent_Call_Log__c> callLogs = [
            SELECT Id, Call_Type__c, Call_Log__c, CreatedDate, Agent__c, CallStatus__c,
            Call_Start_Time__c, CallDuration__c, Call_End_Time__c, Type__c,
            Agent_Daily_Activity__c, Agent_Daily_Activity__r.Date__c
            FROM Agent_Call_Log__c
            WHERE Agent__c IN :userMap.keySet()
            AND Agent_Daily_Activity__r.Date__c = :dateToday
            ORDER BY Agent__c, CreatedDate DESC LIMIT 1
        ];
        system.debug('callLogs'+callLogs);
        // Get only the latest log per agent
        Map<Id, Agent_Call_Log__c> latestLogsMap = new Map<Id, Agent_Call_Log__c>();
        for (Agent_Call_Log__c log : callLogs) {
            if (!latestLogsMap.containsKey(log.Agent__c)) {
                latestLogsMap.put(log.Agent__c, log);
                system.debug('latestLogsMap'+latestLogsMap);
            }
        }
        
        List<Agent_Call_Log__c> offlineLogsToInsert = new List<Agent_Call_Log__c>();
        
        for (Id userId : userMap.keySet()) {
            Agent_Call_Log__c latestLog = latestLogsMap.get(userId);
            system.debug('latestLog'+latestLog);
            
            if (latestLog != null && latestLog.Type__c != 'Offline') {
                Agent_Call_Log__c offlineLog = new Agent_Call_Log__c();
                offlineLog.Agent__c = userId;
                offlineLog.Agent_Daily_Activity__c = latestLog.Agent_Daily_Activity__c;
                offlineLog.Call_Start_Time__c = dateNow;
                offlineLog.Call_End_Time__c = dateNow;
                offlineLog.Type__c = 'Offline';
                offlineLogsToInsert.add(offlineLog);
            }
        }
        
        if (!offlineLogsToInsert.isEmpty()) {
            insert offlineLogsToInsert;
        }
    }
}