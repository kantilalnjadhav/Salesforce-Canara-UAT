public class CR_checkAgentLogoffStatus_Queueable implements Queueable, Database.AllowsCallouts {
    private List<CR_updateAgentStatus_Queueable.AgentStatusInfo> agentsToCheck;
    
    public CR_checkAgentLogoffStatus_Queueable(List<CR_updateAgentStatus_Queueable.AgentStatusInfo> agentsToCheck) {
        this.agentsToCheck = agentsToCheck;
    }

    public void execute(QueueableContext context) {
        List<Agent_Call_Log__c> logsToInsert = new List<Agent_Call_Log__c>();
        String service = Configuration__mdt.getInstance('CR_Agentservice').Value__c;
        String statuscode = Configuration__mdt.getInstance('CR_AgentstatusCode').Value__c;

        for (CR_updateAgentStatus_Queueable.AgentStatusInfo info : agentsToCheck) {
            // Call the status API for this portId
            Map<String, Object> statusResponse = CR_KfintechApiController.agentExtensionStatusAPI(statuscode, info.portId, service);
            System.debug('API statusResponse for portId ' + info.portId + ': ' + statusResponse);

            // Default to creating an Offline log
            Boolean createOfflineLog = true;
            
            // Check for "No Data Found" response
            if (statusResponse != null && statusResponse.containsKey('status')) {
                Object statusObj = statusResponse.get('status');
                if (statusObj instanceof Map<String, Object>) {
                    Map<String, Object> statusMap = (Map<String, Object>)statusObj;
                    
                    // Safely get values with proper type checking
                    Object statusCodeObj = statusMap.get('statuscode');
                    Object messageObj = statusMap.get('message');
                    
                    String statusCodeStr = (statusCodeObj != null) ? String.valueOf(statusCodeObj) : '';
                    String messageStr = (messageObj != null) ? String.valueOf(messageObj) : '';
                    
                    System.debug('Status code: ' + statusCodeStr + ', Message: ' + messageStr);
                    
                    // If "No Data Found", still create the log
                    if (statusCodeStr == '201' && messageStr == 'No Data Found') {
                        System.debug('Agent with portId ' + info.portId + ' not found in system or already logged off');
                        // We'll still create the Offline log below
                    }
                }
            }
            
            // Check for LOGOFF status in response
            if (statusResponse != null && statusResponse.containsKey('response')) {
                Object responseObj = statusResponse.get('response');
                if (responseObj instanceof Map<String, Object>) {
                    Map<String, Object> responseMap = (Map<String, Object>)responseObj;
                    
                    if (responseMap.containsKey('list')) {
                        Object listObj = responseMap.get('list');
                        if (listObj instanceof List<Object>) {
                            List<Object> listVal = (List<Object>)listObj;
                            
                            for (Object obj : listVal) {
                                if (obj instanceof Map<String, Object>) {
                                    Map<String, Object> message = (Map<String, Object>)obj;
                                    
                                    // Safely get values
                                    String extStatus = message.get('ExtStatus') != null ? 
                                        String.valueOf(message.get('ExtStatus')) : '';
                                    String agentName = message.get('AgentName') != null ? 
                                        String.valueOf(message.get('AgentName')) : '';
                                    
                                    System.debug('Checking agentName: ' + agentName + ', extStatus: ' + extStatus + ', info.portId: ' + info.portId);
                                    
                                    if (extStatus != null && extStatus.trim().toUpperCase() == 'LOGOFF' && agentName == info.portId) {
                                        // Only now create the Offline log
                                        Agent_Call_Log__c log = new Agent_Call_Log__c();
                                        log.Type__c = 'Offline';
                                        log.Agent__c = info.userId;
                                        log.Agent_Daily_Activity__c = info.agentActivityId;
                                        //log.Call_Start_Time__c = System.now();
                                        log.Call_End_Time__c = System.now();
                                        logsToInsert.add(log);
                                        System.debug('Prepared Offline log for agent: ' + info.userId);
                                        createOfflineLog = false; // We've already created the log
                                        break;
                                    }
                                }
                            }
                        }
                    }
                }
            }
            
            // If we didn't find LOGOFF status but got "No Data Found", create the log anyway
            if (createOfflineLog) {
                System.debug('Creating Offline log for agent: ' + info.userId + ' due to No Data Found or other reason');
                Agent_Call_Log__c log = new Agent_Call_Log__c();
                log.Type__c = 'Offline';
                log.Agent__c = info.userId;
                log.Agent_Daily_Activity__c = info.agentActivityId;
                //log.Call_Start_Time__c = System.now();
                log.Call_End_Time__c = System.now();
                logsToInsert.add(log);
            }
        }
        
        if (!logsToInsert.isEmpty()) {
            insert logsToInsert;
            System.debug('Inserted ' + logsToInsert.size() + ' Offline log entries');
        } else {
            System.debug('No Offline logs to insert.');
        }
    }
}