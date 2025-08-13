public class CR_TriggerControl {
    public static Metadata_Control_Settings__c config=Metadata_Control_Settings__c.getInstance();
    
    //EmailMessage Trigger
    public static Boolean skipCR_EmailMessageTrigger =config!=null?config.Disable_EmailMessage_Trigger__c:false; 
    
    //Agent Call log Trigger
    public static Boolean skipCR_AgentCallLogTrigger =config!=null?config.Disable_Agent_Call_Log_Trigger__c:false; 
    
    //Call log Trigger
    public static Boolean skipCR_CallLogTrigger =config!=null?config.Disable_Call_Log_Trigger__c:false; 
    
    //Logout Event Trigger
    public static Boolean skipCR_LogoutEventTrigger =config!=null?config.Disable_LogoutEventTrigger__c:false; 
}