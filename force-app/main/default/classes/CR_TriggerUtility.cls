/***************************************************************************************************
* Class Name      : CR_TriggerUtility
* Description     : Global class that checks whether the trigger is active based on metadata before invoking the trigger handler methods.
* Author          : Samadhan P Rajgire
* Created Date    : 19-Dec-2024
* Company Name    : Centelon IT Solutions
* Last Modified   : 
* Modified By     : 
* Version History : 
*      Version    | Modified By       | Modified Date  | Description
*      1.0        | Samadhan          | 19-Dec-2024    | Initial version
*      [Other versions can be added here]
***************************************************************************************************/
global class CR_TriggerUtility {
	global static Boolean isTriggerActive(String triggerName) {
    try {
        
        CR_Trigger_Configuration__mdt config = [
            SELECT CR_Active__c
            FROM CR_Trigger_Configuration__mdt
            WHERE CR_Trigger_Name__c = :triggerName
            LIMIT 1
        ];
        
       /* if (config == null) {
            System.debug('No configuration found for trigger: ' + triggerName);
            return false;
        }*/
        
        return config.CR_Active__c;
    } catch (Exception e) {
        System.debug('Error checking trigger status: ' + e.getMessage()+ e.getStackTraceString());
        return false;
    }
}
}