public class CR_AgentCallLogTriggerHandler {
    
    public static void handleInsert(List<Agent_Call_Log__c> newList) {
        try {
            System.debug(':::::CR_AgentCallLogTriggerHandler.handleInsert::::::');
            
            Set<Id> dailyActivityIds = new Set<Id>();
            for (Agent_Call_Log__c log : newList) {
                if (log.Agent_Daily_Activity__c != null) {
                    dailyActivityIds.add(log.Agent_Daily_Activity__c);
                }
            }
            
            if (dailyActivityIds.isEmpty()) return;
            
            List<Agent_Call_Log__c> agentCallLogs = [
                SELECT Id, CallDuration__c, Type__c, Call_Type__c, Agent_Daily_Activity__c, 
                Call_Log__c,Call_Log__r.Call_Answered__c ,Call_Log__r.Call_Type__c 
                FROM Agent_Call_Log__c 
                WHERE Agent_Daily_Activity__c IN :dailyActivityIds AND Call_End_Time__c != NULL 
                ORDER BY CreatedDate DESC
            ];
            
            Map<Id, AgentDailyActivity__c> activitiesToUpdate = new Map<Id, AgentDailyActivity__c>();
            Map<Id, Set<Id>> activitiesCallLogIdMap = new Map<Id, Set<Id>>();
            Map<Id, CR_Call_Log__c> callLogsToUpdate = new Map<Id, CR_Call_Log__c>();
            
            for (Agent_Call_Log__c log : agentCallLogs) {
                Integer seconds = convertToSeconds(log.CallDuration__c);
                if (seconds <= 0) continue;
                
                // Update AgentDailyActivity
                AgentDailyActivity__c activity = activitiesToUpdate.get(log.Agent_Daily_Activity__c);
                if (activity == null) {
                    activity = new AgentDailyActivity__c(Id = log.Agent_Daily_Activity__c);
                    activitiesToUpdate.put(log.Agent_Daily_Activity__c, activity);
                }
                
                // Update CR_Call_Log__c if exists
                CR_Call_Log__c callLog;
                if (log.Call_Log__c != null) {
                    callLog = callLogsToUpdate.get(log.Call_Log__c);
                    if (callLog == null) {
                        callLog = new CR_Call_Log__c(Id = log.Call_Log__c);
                        callLogsToUpdate.put(log.Call_Log__c, callLog);
                    } 
                    if(log.Call_Log__r.Call_Type__c  == 'Incoming Call'){
                        if (!activitiesCallLogIdMap.containsKey(log.Agent_Daily_Activity__c)) {
                            activitiesCallLogIdMap.put(log.Agent_Daily_Activity__c, new Set<Id>());
                        }
                        activitiesCallLogIdMap.get(log.Agent_Daily_Activity__c).add(log.Call_Log__c);
                    }
                    
                }
                
                switch on log.Type__c {
                    when 'Break' {
                        activity.Lunch_Time__c = (activity.Lunch_Time__c ?? 0) + seconds;
                    }
                    when 'Wrap-up' {
                        activity.Wrap_Time__c = (activity.Wrap_Time__c ?? 0) + seconds;
                        if (callLog != null)
                            callLog.Wrap_Time__c = (callLog.Wrap_Time__c ?? 0) + seconds;
                    }
                    when 'Hold' {
                        activity.Hold_Time__c = (activity.Hold_Time__c ?? 0) + seconds;
                        if (callLog != null)
                            callLog.Hold_Time__c = (callLog.Hold_Time__c ?? 0) + seconds;
                    }
                    when 'Talk' {
                        activity.Talk_Time__c = (activity.Talk_Time__c ?? 0) + seconds;
                        if (callLog != null)
                            callLog.Talk_Time__c = (callLog.Talk_Time__c ?? 0) + seconds;
                    }
                    when 'Available', 'Busy', 'Outbound' {
                        activity.Idle_Time__c = (activity.Idle_Time__c ?? 0) + seconds;
                    }
                    when 'Short Break - Morning', 'Short Break - Evening' {
                        activity.Break_Time__c = (activity.Break_Time__c ?? 0) + seconds;
                    }
                    when 'Reserve', 'Dial' {
                        activity.Ring_Time__c = (activity.Ring_Time__c ?? 0) + seconds;
                        if (callLog != null && log.Type__c == 'Dial')
                            callLog.Ring_Time__c = (callLog.Ring_Time__c ?? 0) + seconds;
                    }
                    when else {
                        // Unhandled types can be logged if needed
                    }
                }
            }
            for (Id activityId : activitiesCallLogIdMap.keySet()) {
                activitiesToUpdate.get(activityId).Total_Calls_Inbound__c = activitiesCallLogIdMap.get(activityId).size();
                Decimal talkTime = activitiesToUpdate.get(activityId).Talk_Time__c != null ? activitiesToUpdate.get(activityId).Talk_Time__c : 0;
                Decimal holdTime = activitiesToUpdate.get(activityId).Hold_Time__c != null ? activitiesToUpdate.get(activityId).Hold_Time__c : 0;
                Decimal wrapTime = activitiesToUpdate.get(activityId).Wrap_Time__c != null ? activitiesToUpdate.get(activityId).Wrap_Time__c : 0;
                Decimal handleTime = talkTime + holdTime + wrapTime;
                Decimal totalAnswered = activitiesToUpdate.get(activityId).Total_Calls_Inbound__c != null ? activitiesToUpdate.get(activityId).Total_Calls_Inbound__c : 0;
                activitiesToUpdate.get(activityId).Average_Handle_Time__c = totalAnswered > 0 ? (handleTime / totalAnswered)  : 0;
            }
            if (!activitiesToUpdate.isEmpty()) {
                try {
                    System.debug('activitiesToUpdate::'+activitiesToUpdate.size());
                    System.debug('callLogsToUpdate::'+callLogsToUpdate.size());
                    update activitiesToUpdate.values();
                    if (!callLogsToUpdate.isEmpty()) {
                        update callLogsToUpdate.values();
                    }
                } catch (Exception e) {
                    String ids = String.join(activitiesToUpdate.KeySet(), ',');
                    System.debug('Error updating daily activities: ' + e.getMessage());
                    CR_HandleCustomException.LogException(e, ids);
                }
            }
            
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    public static void handleDelete(List<Agent_Call_Log__c> oldList) {
        handleInsert(oldList);        
    }
    
    private static Integer convertToSeconds(String timeStr) {
        if (String.isBlank(timeStr)) return 0;
        List<String> parts = timeStr.split(':');
        if (parts.size() != 3) return 0;
        return (parts[0].isNumeric() ? Integer.valueOf(parts[0]) : 0) * 3600 +
            (parts[1].isNumeric() ? Integer.valueOf(parts[1]) : 0) * 60 +
            (parts[2].isNumeric() ? Integer.valueOf(parts[2]) : 0);
    }
}