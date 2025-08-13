public without sharing class CR_getCallcenterAgentDetails {
    public class agentDetailsWrapper{
        @AuraEnabled  public string agentName { get; set; }
        @AuraEnabled  public string port { get; set; }
        @AuraEnabled  public string callType { get; set; }
        @AuraEnabled  public string callStatus { get; set; }
        @AuraEnabled  public string cli { get; set; }
        @AuraEnabled  public string since { get; set; }
        @AuraEnabled public string logTime { get; set; }
        @AuraEnabled public  Integer totalCalls { get; set; }
        @AuraEnabled public  string services { get; set; }
        @AuraEnabled public  string statusTime { get; set; }
    }
    public class trunkCallDetails{
        @AuraEnabled public string trunkService { get; set; }
        @AuraEnabled public string trunkCli { get; set; }
        @AuraEnabled public string investorName { get; set; }
        @AuraEnabled public string trunkStartTime { get; set; }
        @AuraEnabled public string trunkcallduration { get; set; }
        @AuraEnabled public string trunkwaitduration { get; set; }
        @AuraEnabled public string trunkstatus { get; set; }
        @AuraEnabled public string agentName { get; set; } 
    }
    
    public class AgentResponseWrapper {
        @AuraEnabled public List<agentDetailsWrapper> agents { get; set; }
        @AuraEnabled public Integer totalIdle { get; set; }
        @AuraEnabled public Integer totalInCall { get; set; }
        @AuraEnabled public Integer totalBreak { get; set; }
        @AuraEnabled public Integer totalWrapUp { get; set; }
        @AuraEnabled public Integer totalCount { get; set; }
        @AuraEnabled public List<trunkCallDetails> trunkCallDetails { get; set; }
    }
    @AuraEnabled(cacheable=false)
    public static  AgentResponseWrapper getAgentDetails(){
        datetime dateNow = System.now();
        date dateToday = dateNow.date();
        List<agentDetailsWrapper> agentWrapper = new List<agentDetailsWrapper>();
        List<Agent_Call_Log__c> agentLog = new List<Agent_Call_Log__c>();
        List<User> callcenterUser = [
            SELECT Id, Name,FirstName,LastName, CTI_Port__c,CR_CTI_Services__c,
            (SELECT Id, Call_Type__c, Call_Log__c,Call_Log__r.CLI__c, CreatedDate,Agent__c,CallStatus__c,CallNumber__c,Call_Start_Time__c,CallDuration__c,Call_End_Time__c,Type__c,Agent_Daily_Activity__r.CreatedDate,Status_Check_Time__c
             FROM Agent_Call_Log__r WHERE Agent_Daily_Activity__r.Date__c = : dateToday
             ORDER BY Call_Start_Time__c DESC
             LIMIT 1)
            FROM User Where CTI_Port__c!= null
            
        ];
        // WHERE Profile.Name = 'CR_CallCenterServiceAgent'
        List<AgentDailyActivity__c> activityList = new List<AgentDailyActivity__c>();
        activityList = [SELECT Id FROM AgentDailyActivity__c WHERE  
                        Date__c = :dateToday];
        
        
        //Get Total Call Count
        Map<string,integer>callcount = new Map<string,integer>(); 
        callcount = getcallcount();
        system.debug('callcount'+callcount);
        
        // Collect the latest  records
        map<string,List<string>> agentNameCollection = new  map<string,List<string>>(); 
        List<Agent_Call_Log__c> latestAgentLog = new List<Agent_Call_Log__c>();
        List<Id> callLogIds = new List<Id>();
        for (User user : callcenterUser) {
            if (!user.Agent_Call_Log__r.isEmpty()) {
                agentNameCollection.put(user.Id,new List<string>{user.CTI_Port__c,user.FirstName +' '+user.LastName,user.CR_CTI_Services__c});
                latestAgentLog.add(user.Agent_Call_Log__r[0]);
                callLogIds.add(user.Agent_Call_Log__r[0].Call_Log__c);
            }
        }
        System.debug('callcenterUser::::'+callcenterUser);
        System.debug('agentNameCollection::::'+agentNameCollection);
        //get count of calls for each agent
        
        
        // Adding to wrapper
        system.debug('latestLogs'+latestAgentLog);
        string status;
        string statusTime;
        Integer idleCount = 0;
        Integer inCallCount = 0;
        Integer BreakCount = 0;
        Integer TotalCount = 0;
        Integer wrapupCount = 0;
        for(Agent_Call_Log__c logData : latestAgentLog){
            if(logData.Call_Type__c =='Missed Call' || logData.CallStatus__c =='Disconnected' ||
               logData.Call_Type__c == Null && logData.Type__c == 'Available'){
                   status = 'IDLE';
                   idleCount++;
                   
               }else if((logData.Call_Type__c == 'Outgoing Call' ) && logData.Type__c =='Talk' ){
                   status = 'INCALL(DIAL)';
                   inCallCount++;
               }else if((logData.Call_Type__c == 'Incoming Call') && logData.Type__c =='Talk' ){
                   status = 'INCALL';
                   inCallCount++;
               } else if(logData.Call_Type__c == Null && logData.Type__c == 'Break'){
                   status = 'Lunch Break';
                   BreakCount++;
               }else if(logData.Call_Type__c == Null && logData.Type__c == 'Short Break - Morning'){
                   status = 'Short Break - Morning';
                   BreakCount++;
               }else if(logData.Call_Type__c == Null && logData.Type__c == 'Short Break - Evening'){
                   status = 'Short Break - Evening';
                   BreakCount++;
               }else if( logData.Type__c == 'Wrap-up'){
                   status = 'Wrap-up'; 
                   wrapupCount++;
               } else if((logData.Call_Type__c == 'Outgoing Call' ) && logData.Type__c =='Dial' ){
                   status = 'DIAL';
               }else if((logData.Call_Type__c == 'Incoming Call' ) && logData.Type__c =='Reserve' ){
                   status = 'Reserve';
               }else if((logData.Call_Type__c == 'Incoming Call' || logData.Call_Type__c == 'Outgoing Call') && logData.Type__c =='Hold' ){
                   status = 'Hold';
               }else if(logData.Call_Type__c == Null && logData.Type__c == 'Busy'){
                   status = 'BUSY';
                   idleCount++;
               }else if( logData.Type__c == 'Outbound'){
                   status = 'IDLE(Outbound)';
                   idleCount++;
               }else if( logData.Type__c == 'IDLE - RESERVE'){
                   status = 'IDLE(RESERVE)';
                   idleCount++;
               }
            system.debug('status'+status);
            agentDetailsWrapper agentStatus = new agentDetailsWrapper();
            IF(logData.Type__c !='offline'){
                agentStatus.agentName = agentNameCollection.get(logData.Agent__c)[1];
                agentStatus.callType   =   logData.Call_Type__c;
                agentStatus.callStatus =   status;
                agentStatus.StatusTime  = logData.Call_Start_Time__c.format('hh:mm a','Asia/Kolkata');
                agentStatus.logTime = logData.Agent_Daily_Activity__r.CreatedDate.format('hh:mm a','Asia/Kolkata');
                string agentPort = agentNameCollection.get(logData.Agent__c)[0];
                agentStatus.port   =   agentNameCollection.get(logData.Agent__c)[0];
                if(logData.Type__c == 'Talk' ||logData.Type__c == 'Reserve' ||logData.Type__c == 'Hold' ){
                    agentStatus.cli  = logData.Call_Log__r.CLI__c;
                }
                string service = CR_getCallcenterAgentDetails.getPicklistLabels(agentNameCollection.get(logData.Agent__c)[2]);
                agentStatus.services = service;
                agentStatus.totalCalls = callcount.get(logData.Agent__c);
                agentStatus.since = logData.CallDuration__c;
                
                agentWrapper.add(agentStatus);
                
                /*     if (status == 'IDLE' && logData.CallDuration__c != null) {
List<String> parts = logData.CallDuration__c.split(':');
if (parts.size() == 3 && Integer.valueOf(parts[0]) >= 1) {
Datetime timenow = Datetime.now();
Datetime lastChecked = logData.Status_Check_Time__c;
system.debug('lastChecked'+lastChecked);
//getAgentStatus(agentPort,service,'9');
if (lastChecked == null || timenow.getTime() - lastChecked.getTime() >= (60 * 60 * 1000)) {
getAgentStatus(agentPort, service, '9');
logData.Status_Check_Time__c = timenow;
update logData; // DML
System.debug('Call Duration is > 1 hour, API check done');
} else {
System.debug('skipping API call');
}

}
}*/
            }
        }
        List<trunkCallDetails> trunkWrapperList = new List<trunkCallDetails>();
        List<CR_Call_Log__c> trunkList = CR_getCallcenterAgentDetails.trunkCallDetails();
        if(!trunkList.isempty()){
            for(CR_Call_Log__c trunkData : trunkList ) {
                trunkCallDetails trunkwrapper = new  trunkCallDetails(); 
                trunkwrapper.trunkCli = trunkData.CLI__c;
                trunkwrapper.investorName = trunkData.Contact__r.name;
                trunkWrapper.trunkStartTime = trunkData.CallStartTime__c.format('hh:mm a','Asia/Kolkata');
                trunkwrapper.trunkcallduration = trunkData.IVR_Call_Duration__c;
                trunkwrapper.trunkwaitduration = trunkData.CR_Call_wait_Duration__c;
                trunkwrapper.trunkstatus = trunkData.Trunk_View_Status__c;
                //string trunkServices = CR_getCallcenterAgentDetails.getserviceforTrunkCalls(trunkData.DNI__c);
                trunkwrapper.trunkService = trunkData.DNI__c;
                if (!trunkData.Agent_Call_Log__r.isEmpty() && trunkData.Agent_Call_Log__r[0].Agent__c != null) {
                    trunkwrapper.agentName =trunkData.Agent_Call_Log__r[0].Agent__r.FirstName+ ' '+trunkData.Agent_Call_Log__r[0].Agent__r.LastName;
                }
                trunkWrapperList.add(trunkwrapper);
            } 
            
        }
        
        agentResponseWrapper response = new agentResponseWrapper();
        response.agents = agentWrapper;
        response.totalIdle = idleCount;
        response.totalInCall = inCallCount;
        response.totalBreak = breakCount;
        response.totalWrapUp = wrapupCount;
        response.totalCount = idleCount + inCallCount + breakCount + wrapupCount;
        response.trunkCallDetails = trunkWrapperList;
        return response;
        
    }
    public static map<string,integer> getcallcount(){
        datetime dateNow = System.now();
        date dateToday = dateNow.date();   
        List<User> callcenterUser = [
            SELECT Id, Name,FirstName,LastName, CTI_Port__c,
            (SELECT Id, Call_Type__c, Call_Log__c, CreatedDate,Agent__c,CallStatus__c,Call_Start_Time__c,CallDuration__c,Call_End_Time__c,Type__c,Agent_Daily_Activity__r.CreatedDate
             FROM Agent_Call_Log__r WHERE Agent_Daily_Activity__r.Date__c = : dateToday
             ORDER BY CreatedDate DESC
            )
            FROM User];
        map<string,integer> callCount = new  map<string,integer>(); 
        
        for (User userRecord : callcenterUser) {
            Integer count = 0;
            Set<Id> callLogIds = new Set<Id>();
            for (Agent_Call_Log__c log : userRecord.Agent_Call_Log__r) {
                if (log.Type__c != null && log.Type__c.contains('Talk')) {
                    count++;
                    if(log.Call_Log__c != null){
                        callLogIds.add(log.Call_Log__c);
                    }
                    
                }
            }
            
            callCount.put(userRecord.Id, callLogIds.size());
        }
        
        return callCount;
    }
    public static List<CR_Call_Log__c> trunkCallDetails() {
        Datetime currentTime = Datetime.now();
        // Fetch today's records where Trunk_View_Status__c is not 'END'
        List<CR_Call_Log__c> callLogs = [
            SELECT Id, CLI__c, CallStartTime__c, IVR_Call_Duration__c, CR_Call_wait_Duration__c, Trunk_View_Status__c,DNI__c,CreatedDate,Contact__r.name,
            (SELECT Id, Agent__c,Agent__r.FirstName,Agent__r.LastName,Agent__r.Name,LastModifiedDate   FROM Agent_Call_Log__r where Type__c ='Talk' ORDER BY CreatedDate DESC)
            FROM CR_Call_Log__c
            WHERE CreatedDate = TODAY   and Trunk_View_Status__c != NULL  and CLI__c != null
            
            ORDER BY CallStartTime__c DESC
        ];
        //Trunk_View_Status__c != 'END'
        
        Map<String, CR_Call_Log__c> latestCallsPerCLI = new Map<String, CR_Call_Log__c>();
        
        for (CR_Call_Log__c log : callLogs) {
            if ((!latestCallsPerCLI.containsKey(log.CLI__c) && log.Trunk_View_Status__c != 'END' && log.Trunk_View_Status__c !='Feedback' )||((log.Trunk_View_Status__c == 'END'|| log.Trunk_View_Status__c =='Feedback') &&  (currentTime.getTime() - log.CreatedDate.getTime()) <= (2 * 60 * 1000) ))    {
                
                latestCallsPerCLI.put(log.CLI__c, log);
            }
        }
        
        return latestCallsPerCLI.values();
    }
    public static String getPicklistLabels(String valueString) {
        if (String.isBlank(valueString)) {
            return '';
        }
        
        Map<String, String> valueLabelMap = new Map<String, String>{
            '26' => 'CRMF Investor',
                '89' => 'CRMF VRM Outbound',
                '91' => 'CRMF VRM Inbound',
                '93' => 'CRMF DIST - EAST',
                '94' => 'CRMF DIST - WEST',
                '95' => 'CRMF DIST - NORTH',
                '96' => 'CRMF DIST - SOUTH',
                '97' => 'CRMF DIST',
                '99' => 'CRMF SALES FORCE',
                '100' => 'CRMF Investor OUTBOUND',
                '101' => 'CRMF Distributor Outbound'
                };
                    
                    List<String> values = valueString.split(';');
        List<String> labels = new List<String>();
        
        for (String val : values) {
            if (valueLabelMap.containsKey(val)) {
                labels.add(valueLabelMap.get(val));
            }
        }
        
        return String.join(labels, ', ');
    }
    
    /*
public static void getAgentStatus(string portid,string service,string statusCode,string userId){
map<string,object> returnMap = new map<string,object>();
if (service != null && service.contains(';')) {
service = service.split(';')[0];
}
system.debug('service'+service);
if (service != null){
returnMap = CR_KfintechApiController.agentExtensionStatusAPI(statusCode,portid,service);
string returnMessage;
String jsonString = JSON.serialize(returnMap);
Map<String, Object> deserializedData = (Map<String, Object>) JSON.deserializeUntyped(jsonString);
if (deserializedData .containsKey('response')) {
Map<String, Object> responseMap = (Map<String, Object>) deserializedData .get('response');
List<Object> listVal = (List<Object>) responseMap.get('list');

if (!listVal.isEmpty()) {
Map<String, Object> firstEntry = (Map<String, Object>) listVal[0];
returnMessage = (String) firstEntry.get('ReturnMessage');
}
}

system.debug('returnMessage'+returnMessage);
if(returnMessage == 'LOGOFF'){
CR_SoftPhoneCallLogs.createAgentStatusLog('offline',false);
}
}
}
*/
}