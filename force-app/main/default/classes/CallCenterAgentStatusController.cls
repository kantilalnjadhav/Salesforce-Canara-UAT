public without sharing class CallCenterAgentStatusController {
    @AuraEnabled
    public static List<Map<String, String>> manageAgentService(List<String> agentIds, String serviceId, String action) {
         System.debug(serviceId);
         System.debug(agentIds);
        List<Map<String, String>> result = new List<Map<String, String>>();
        if (agentIds == null || agentIds.isEmpty()) {
            throw new AuraHandledException('Agent ID is required.');
        }
        if ((action != 'Read') && String.isBlank(serviceId)) {
            throw new AuraHandledException('Service ID is required.');
        }
       
        // Predefined mapping: ReturnMessage => ServiceID
        Map<String, String> serviceMessageToIdMap = new Map<String, String>{
            'CRMF Investor' => '26',
            //'CRMF VRM Outbound' => '89',
            //'CRMF VRM Inbound' => '91',
            'CRMF DIST - EAST' => '93',
            'CRMF DIST - WEST' => '94',
            'CRMF DIST - NORTH' => '95',
            'CRMF DIST - SOUTH' => '96'
            //'CRMF DIST' => '97',
            //'CRMF SALES FORCE' => '99',
            //'CRMF Investor OUTBOUND' => '100',
            //'CRMF Distributor Outbound' => '101'
        };

        // Query all users at once for efficiency - ADD CTI_Service_Text__c
        Map<String, User> userMap = new Map<String, User>();
        for (User u : [SELECT Id, Name, CR_CTI_Services__c, CTI_Port__c, CTI_Service_Text__c FROM User WHERE CTI_Port__c IN :agentIds]) {
            userMap.put(u.CTI_Port__c, u);
        }

        for (String agentId : agentIds) {
            User u = userMap.get(agentId);
            if (u == null) continue;

            List<String> serviceList = new List<String>();
            // FIXED: Read from CTI_Service_Text__c instead of CR_CTI_Services__c to preserve order
            if(String.isNotBlank(u.CTI_Service_Text__c)){
                for(String s :u.CTI_Service_Text__c.split(';')){
                    if (!String.isBlank(s)) serviceList.add(s.trim());
                    }
                }
                System.debug('Initial serviceList for agentId ' + agentId + ': ' + serviceList);

            // Always get the latest services from the API (source of truth)
            Map<String, Object> responseData = fetchAgentData(agentId, '26', '8');
                        System.debug('DEBUG: API response for agentId ' + agentId + ': ' + responseData);
            if (responseData != null && responseData.containsKey('response')) {
                Object responseObj = responseData.get('response');
                if (responseObj instanceof Map<String, Object>) {
                    Map<String, Object> responseMap = (Map<String, Object>) responseObj;
                    if (responseMap.containsKey('list')) {
                        Object listObj = responseMap.get('list');
                        if (listObj instanceof List<Object>) {
                            List<Object> listData = (List<Object>) listObj;
                            for (Object entry : listData) {
                                if (entry instanceof Map<String, Object>) {
                                    Map<String, Object> record = (Map<String, Object>) entry;
                                    if (record.containsKey('ReturnMessage')) {
                                        String returnMsg = String.valueOf(record.get('ReturnMessage'));
                                        System.debug('DEBUG: ReturnMessage for agentId ' + agentId + ': ' + returnMsg);
                                        List<String> serviceNames = returnMsg.split(',');
                                        for (String name : serviceNames) {
                                            String cleanName = name.trim();
                                            if (serviceMessageToIdMap.containsKey(cleanName)) {
                                                String mappedId = serviceMessageToIdMap.get(cleanName);
                                                 if (!serviceList.contains(mappedId)) {
    													serviceList.add(mappedId);
																	}
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Attach/Detach log
            if (action == 'Attach') {
                System.debug('DEBUG: Attaching serviceId ' + serviceId + ' to agentId ' + agentId);
                callAgentStatusAPI('6', serviceId, agentId);
                Integer idx = serviceList.indexOf(serviceId);
                if (idx != -1) {
                    serviceList.remove(idx); // Remove if already present
                }
                serviceList.add(serviceId); // Always add to the end
                System.debug('ServiceId ' + serviceId + ' added/moved to end. New sequence: ' + serviceList);
                updateUser(agentId, serviceList);
            }
            else if (action == 'Detach') {
                System.debug('DEBUG: Detaching serviceId ' + serviceId + ' from agentId ' + agentId);
                callAgentStatusAPI('7', serviceId, agentId);
                Integer idx = serviceList.indexOf(serviceId);
                if (idx != -1) {
                    serviceList.remove(idx);
                    System.debug('ServiceId ' + serviceId + ' removed. New sequence: ' + serviceList);
                } else {
                    // Don't add the service back if it's not found - just log that it wasn't present
                    System.debug('ServiceId ' + serviceId + ' not present. Sequence unchanged: ' + serviceList);
                }
                updateUser(agentId, serviceList);
            }

            // For Read, or after update, return the current list
            for (String sid : serviceList) {
                Map<String, String> row = new Map<String, String>();
                row.put('AgentId', agentId);
                row.put('AgentName', u.Name);
                row.put('ServiceID', sid);
                result.add(row);
            }
        }
        System.debug('DEBUG: Final result list: ' + result);
        return result;
    }

    @AuraEnabled(cacheable=false)
    public static Map<String, Object> fetchAgentData(String agentId, String serviceId, String statusCode) {
        try {
            Map<String, Object> responseData = CR_KfintechApiController.agentExtensionStatusAPI(statusCode, agentId, serviceId);
            System.debug('DEBUG: fetchAgentData API response: ' + responseData);
            return responseData;
        } catch(Exception ex) {
            System.debug('DEBUG: Error in fetchAgentData: ' + ex.getMessage());
            throw new AuraHandledException('Failed to fetch data from API');
        }
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getAgentFullNames(List<String> agentNames) {
        Map<String, String> result = new Map<String, String>();
        if (agentNames == null || agentNames.isEmpty()) return result;
        for (User u : [SELECT Name, CTI_Port__c FROM User WHERE CTI_Port__c IN :agentNames]) {
            if (u.CTI_Port__c != null) {
                result.put(u.CTI_Port__c, u.Name);
            }
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAllAgents() {
        List<Map<String, String>> agentList = new List<Map<String, String>>();
        for (User u : [SELECT Id, Name, CTI_Port__c FROM User WHERE CTI_Port__c != null ORDER BY Name]) {
            Map<String, String> agentMap = new Map<String, String>();
            agentMap.put('label', u.Name + ' - ' + u.CTI_Port__c);
            agentMap.put('value', u.CTI_Port__c);
            agentList.add(agentMap);
        }
        return agentList;
    }

    @AuraEnabled
    public static List<Map<String, String>> getAllAgentServices() {
        List<Map<String, String>> result = new List<Map<String, String>>();
        for (User u : [SELECT Name, CTI_Port__c, CR_CTI_Services__c, CTI_Service_Text__c FROM User WHERE CTI_Port__c != null ORDER BY Name]) {
            Map<String, String> row = new Map<String, String>();
            row.put('AgentName', u.Name);
            row.put('PortId', u.CTI_Port__c);
            row.put('ServiceIDs', u.CTI_Service_Text__c != null ? u.CTI_Service_Text__c : '');
            result.add(row);
        }
        return result;
    }

    public static void updateUser(String agentId, List<String> serviceList) {
        List<User> users = [SELECT Id, CR_CTI_Services__c, CTI_Port__c, CTI_Service_Text__c FROM User WHERE CTI_Port__c = :agentId LIMIT 1];
        if (!users.isEmpty()) {
            User u = users[0];
            u.CR_CTI_Services__c = String.join(serviceList, ';');
            System.debug('Service List: ' + String.join(serviceList, ';'));
            String serviceText = String.join(serviceList, ';');
              if (serviceText.length() > 255) {
                serviceText = serviceText.substring(0, 252) + '...';
            }
            u.CTI_Service_Text__c = serviceText;
            //u.CTI_Service_Text__c = String.join(serviceList, ';');
            update u;
            System.debug('Updated user ' + agentId + ' with services in order: ' + u.CR_CTI_Services__c);
            User checkUser = [SELECT CR_CTI_Services__c, CTI_Service_Text__c FROM User WHERE Id = :u.Id];
            System.debug('After update, user field value: ' + checkUser.CR_CTI_Services__c);
            System.debug('After update, CTI_Service_Text__c value: ' + checkUser.CTI_Service_Text__c);
        }
    }

    @future(callout=true)
    public static void callAgentStatusAPI(String status, String service, String portId) {
        CR_KfintechApiController.agentExtensionStatusAPI(status, portId, service);
    }
}