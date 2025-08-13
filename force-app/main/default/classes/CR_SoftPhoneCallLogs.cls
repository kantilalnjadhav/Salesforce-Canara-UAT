public class CR_SoftPhoneCallLogs {
    @AuraEnabled     
    public static void createAgentStatusLog(String agentType){
        try{  
            string loggedAgent = UserInfo.getUserId();
            datetime dateNow = System.now();
            date dateToday = dateNow.date();
            string agentActivityId;
            system.debug('agentType'+agentType);
            system.debug('dateNow'+dateNow);
            
            Agent_Call_Log__c lastLog = null;
            List<Agent_Call_Log__c> lastCallLogs =[SELECT Id,Call_End_Time__c,Type__c,Call_Log__c,Call_Type__c,CreatedDate 
                                                   FROM Agent_Call_Log__c WHERE Agent__c = : loggedAgent AND DAY_ONLY(CreatedDate) = : dateToday 
                                                   ORDER BY CreatedDate DESC LIMIT 1];
            if(!lastCallLogs.isEmpty()){
                lastLog = lastCallLogs[0];
            }
            system.debug('lastCallLogs'+lastCallLogs);
            system.debug('lastLog'+lastLog);
            
            // CHECK: If agent is currently on a call, don't set them as Available
            if(agentType == 'Available' && lastLog != null && 
               (lastLog.Type__c == 'Talk' || lastLog.Type__c == 'Hold' || lastLog.Type__c == 'Ringing' || lastLog.Type__c == 'Dial')) {
                system.debug('Agent is currently on a call. Cannot set status to Available using api call.');
                return;
            }
            
            if(agentType == 'Available' && lastLog != null && lastLog.Type__c == 'Available'){
                system.debug('We already have record with Available');
                return;
                
            }
            
            
            User userDetails = [SELECT Id,name,CTI_Port__c FROM user where Id =: loggedAgent limit 1];
            List<AgentDailyActivity__c> activityList = new List<AgentDailyActivity__c>();
            activityList = [SELECT Id FROM AgentDailyActivity__c WHERE 	Agent__c = :loggedAgent 
                            AND Date__c = :dateToday];
            if(!activityList.IsEmpty()){
                agentActivityId = activityList[0].Id; 
            }
            AgentDailyActivity__c newActivity = new AgentDailyActivity__c();
            
            if(activityList.IsEmpty()){
                
                newActivity.Agent__c = loggedAgent;
                newActivity.Date__c = dateToday;
                Insert newActivity;
                agentActivityId = newActivity.Id;
            }
            /*  else{
newActivity = activityList[0];
}*/
            
            List<Agent_Call_Log__c> agentList = new List<Agent_Call_Log__c>();
            
            List<Agent_Call_Log__c>  checkagent = [SELECT Id,Call_End_Time__c,Type__c,Call_Log__c,Call_Log__r.CallEndTime__c,Call_Type__c FROM Agent_Call_Log__c WHERE 
                                                   Agent__c = : loggedAgent AND DAY_ONLY(CreatedDate) = : dateToday 
                                                   ORDER BY CreatedDate DESC LIMIT 1 ] ;
            
            
            
            //insert Agent call Log
            Agent_Call_Log__c agentLog = new Agent_Call_Log__c();
            agentLog.Type__c =agentType;
            agentLog.Call_Start_Time__c= dateNow;
            agentLog.Agent__c =loggedAgent;
            agentLog.Agent_Daily_Activity__c = agentActivityId;
            if(agentType=='Wrap-up' && !checkagent.IsEmpty() && (checkagent[0].Type__c == 'Talk' || checkagent[0].Type__c == 'Hold') && checkagent[0].Call_Log__c !=null ){
                checkagent[0].Call_End_Time__c = 
                    (checkagent[0].Call_Log__r.CallEndTime__c == null) 
                    ? dateNow 
                    : checkagent[0].Call_Log__r.CallEndTime__c;

                agentLog.Call_Log__c =checkagent[0].Call_Log__c;
                agentLog.Call_Type__c =checkagent[0].Call_Type__c;
            }
            agentList.add(agentLog);
            
            if(!checkagent.IsEmpty() && checkagent[0].Call_End_Time__c == Null && checkagent[0].Type__c != 'Talk'){
                checkagent[0].Call_End_Time__c = dateNow;
            }
            if(!checkagent.IsEmpty()){
              agentList.add(checkagent[0]);  
            } 
            
            //Insert agent call Log
            Upsert agentList;
            
            List<Agent_Call_Log__c>  lastOutbound  =  [SELECT Id,Type__c,Call_Log__c,Call_Type__c FROM Agent_Call_Log__c WHERE 
                                                       Agent__c = : loggedAgent and (Type__c = 'Available' or Type__c = 'Outbound'   ) 
                                                       ORDER BY CreatedDate DESC LIMIT 2 ];
            system.debug('lastOutbound:::'+lastOutbound);
            Boolean updateInbound = false;
            if(!lastOutbound.IsEmpty() && lastOutbound.size() >1 && lastOutbound[1].Type__c == 'Outbound'){
                updateInbound = true;
            }
            system.debug('updateInbound:::'+updateInbound);
            if(userDetails.CTI_Port__c != null && userDetails.CTI_Port__c != ''){
                system.debug('Inside callAgentStatusAPI:::'+agentType);
                if(agentType == 'Available'){
                    callAgentStatusAPI('1', userDetails.CTI_Port__c,'26');
                    //Activate inbound
                    if(updateInbound){
                        callAgentStatusAPI('13', userDetails.CTI_Port__c,'26');
                    }    
                }else if(agentType == 'Short Break - Morning' || agentType == 'Short Break - Evening' || agentType == 'Break'){
                    callAgentStatusAPI('2', userDetails.CTI_Port__c,'26');                
                }else if(agentType == 'Offline' || agentType == 'Busy'){
                    callAgentStatusAPI('0', userDetails.CTI_Port__c,'26');
                }else if(agentType == 'Outbound'){
                    //Deactivate inbound
                    callAgentStatusAPI('15', userDetails.CTI_Port__c,'26');
                }
            }
            
            
            
        }
        catch(Exception e){
            //throw new AuraHandledException('Error creating Agent Call Log: ' + e.getMessage()+e.getStackTraceString());
            System.debug('Error creating Agent Call Log: ' + e.getMessage()+e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    @future(callout=true)
    public static void callAgentStatusAPI(String status, String portId, String service) {
        try{
            CR_KfintechApiController.agentExtensionStatusAPI(status,portId,service);
        } catch (Exception e) {
            System.debug('Error in callAgentStatusAPI: ' + e.getMessage() + '\n' + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
   /* @AuraEnabled(cacheable=false)
    public static String getCurrentAgentStatus() {
        try {
            String loggedAgent = UserInfo.getUserId();
            Date dateToday = System.today();
            
            // Get the most recent call log for today
            List<Agent_Call_Log__c> lastCallLogs = [
                SELECT Id, Type__c, Call_End_Time__c 
                FROM Agent_Call_Log__c 
                WHERE Agent__c = :loggedAgent 
                AND DAY_ONLY(CreatedDate) = :dateToday 
                ORDER BY CreatedDate DESC 
                LIMIT 1
            ];
            
            if (!lastCallLogs.isEmpty()) {
                Agent_Call_Log__c lastLog = lastCallLogs[0];
                // If the last log has no end time, agent is still in that status
                if (lastLog.Call_End_Time__c == null) {
                    System.debug('Current agent status: ' + lastLog.Type__c);
                    return lastLog.Type__c;
                }
            }
            
            // If no active log found, return null (agent is not on a call)
            System.debug('No active call found for agent');
            return null;
            
        } catch (Exception e) {
            System.debug('Error getting current agent status: ' + e.getMessage());
            CR_HandleCustomException.LogException(e, null);
            return null;
        }
    }*/
    
}