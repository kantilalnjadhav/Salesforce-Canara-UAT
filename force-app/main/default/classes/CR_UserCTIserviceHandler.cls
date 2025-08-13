public class CR_UserCTIserviceHandler {
    public static void handleServiceChange(List<User> updatedService, Map<Id, User> oldServiceMap){
        String oldValue;
        String newValue;
        string portId;
        string service;
        for (User newUser : updatedService) {
            User oldUser = oldServiceMap.get(newUser.Id);
            newValue = newUser.CR_CTI_Services__c;
            portId   = newUser.CTI_Port__c;
            service   = newUser.CR_CTI_Services__c;   
            if (oldUser != null ) {
                oldValue = oldUser.CR_CTI_Services__c;
            }
            
            Set<String> oldSet = new Set<String>();
            Set<String> newSet = new Set<String>();
            
            if (oldValue != null) {
                oldSet.addAll(oldValue.split(';'));
            }
            if (newValue != null) {
                newSet.addAll(newValue.split(';'));
            }
            
            Set<String> toDeregister = new Set<String>(oldSet);
            toDeregister.removeAll(newSet);
            if(toDeregister!= Null){
                for (String services : toDeregister) {
                    CR_UserCTIserviceHandler.callAgentStatusAPI('7',portId ,services);
                }
            }
            Set<String> toRegister = new Set<String>(newSet);
            toRegister.removeAll(oldSet);
            if(toRegister!= Null){
                for (String services : toRegister) {
                    CR_UserCTIserviceHandler.callAgentStatusAPI('6',portId,services);
                }
            }
            
        }
        
    }
    @future(callout=true)
    public static void callAgentStatusAPI(String status, String service, String portId) {
        CR_KfintechApiController.agentExtensionStatusAPI(status,service,portId);
    }
}