public with sharing class SoftphoneController {    
    @AuraEnabled
    public static String fetchLoginDetails(String userId, String password) {
        System.debug('Inside fetchLoginDetails. UserId: ' + userId + ', Password: ' + password);
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        
        // Setting the endpoint URL
        request.setEndpoint('https://clientwebsitesuat3.KFintech.com/callingApp_Api/api/v1/loginDetails/login');
        request.setMethod('POST');
        
        // Setting headers
        request.setHeader('Content-Type', 'application/json');
        request.setHeader('Accept', 'application/json');
        
        // Preparing the request body
        Map<String, String> payload = new Map<String, String>{
            'user' => userId,
                'password' => password,
                'session_id' => '123',
                'param1' => 'param1'
                };
                    request.setBody(JSON.serialize(payload));
        
        try {
            System.debug('Sending request: ' + request);
            HttpResponse response = http.send(request);
            System.debug('Response received: ' + response);
            
            // Checking the response status code
            if (response.getStatusCode() == 200) {
                System.debug('Response Body: ' + response.getBody());
                return response.getBody();
            } else {
                System.debug('Failed to fetch login details. Status: ' + response.getStatusCode());
                throw new CalloutException('Failed to fetch login details. Status: ' + response.getStatusCode() + ', Body: ' + response.getBody());
            }
        } catch (CalloutException e) {
            System.debug('CalloutException occurred: ' + e.getMessage());
            throw new CalloutException('Error during API call: ' + e.getMessage());
        } catch (Exception e) {
            System.debug('Unexpected exception occurred: ' + e.getMessage());
            throw new AuraHandledException('Unexpected error: ' + e.getMessage());
        }
    }
    
    
    @AuraEnabled
    public static String newCallDetailsSubmit(String extension, String cli, String serviceId) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint('https://clientwebsitesuat3.KFintech.com/callingApp_Api/api/v1/loginDetails/newCallDetails');
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setBody(JSON.serialize(new Map<String, String>{
            'extension' => extension,
                'cli' => cli,
                'service_id' => serviceId
                }));
        HttpResponse response = http.send(request);
        return response.getBody();
    }
    
    @AuraEnabled
    public static String searchPhoneNumber(String phoneNumber) {
        try {
            System.debug('Searching phone number: ' + phoneNumber);
            
            phoneNumber = normalizePhone(phoneNumber);
            System.debug('Searching normalizePhone number: ' + phoneNumber);
            List<List<sObject>> searchResults = [FIND :phoneNumber IN PHONE FIELDS RETURNING 
                                                 Account(Name, Phone, Id),
                                                 Contact(Name, Phone, MobilePhone, Id)
                                                ];
            
            // Check for results in Account and Contact
            String result = 'Unknown Caller';
            if (!searchResults.isEmpty()) {
                System.debug('Search result: ' + searchResults);
                if(searchResults[0].size() > 0) {
                    result = ((Account) searchResults[0][0]).Name;
                } else if(searchResults[1].size() > 0) {
                    result = ((Contact) searchResults[1][0]).Name;
                }
            } 
            System.debug('result: ' + result);
            return result;
        } catch (Exception e) {
            System.debug('Exception in searchPhoneNumber: ' + e.getMessage());
            throw new AuraHandledException('Error searching phone number: ' + e.getMessage());
        }
    }
    
    
    @AuraEnabled
    public static String getRecordName(String recordId) {
        try {
            if (String.isBlank(recordId) || recordId.length() < 3) { return null; }
            
            String myIdPrefix = recordId.substring(0, 3);
            String objectName = null;
            
            Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
            
            for (Schema.SObjectType stype : gd.values()) {
                Schema.DescribeSObjectResult r = stype.getDescribe();
                String prefix = r.getKeyPrefix();
                
                if (prefix != null && prefix.equals(myIdPrefix)) {
                    objectName = r.getName();
                    break;
                }
            }
            
            if (objectName != null) {
                String soqlQuery = 'SELECT Id, Name FROM ' + String.escapeSingleQuotes(objectName) + ' WHERE Id = :recordId WITH SECURITY_ENFORCED';
                SObject record = Database.query(soqlQuery);
                
                if (record != null) { return (String)record.get('Name'); }
            }
            
            return null;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching record: ' + e.getMessage() + e.getLineNumber());
        }
    }
    
    @AuraEnabled
    public static CTIUserSettingsWrapper getUserCTISettings() {
        User currentUser = [SELECT CTI_Port__c, CTI_User_Password__c, CTI_User_Preference__c 
                            FROM User 
                            WHERE Id = :UserInfo.getUserId()
                            LIMIT 1];
        
        return new CTIUserSettingsWrapper(
            currentUser.CTI_Port__c,
            currentUser.CTI_User_Password__c,
            currentUser.CTI_User_Preference__c
        );
    }
    
    @AuraEnabled
    public static void updateUserCTISettings(CTIUserSettingsWrapper wrapper) {
        User currentUser = [SELECT Id, CTI_User_Preference__c FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        
        currentUser.CTI_User_Preference__c = wrapper.ctiUserPreference;
        update currentUser;
    }
    
    public class CTIUserSettingsWrapper {
        @AuraEnabled
        public String ctiPort {get; set;}
        @AuraEnabled
        public String ctiUserPassword {get; set;}
        @AuraEnabled
        public String ctiUserPreference {get; set;}
        
        public CTIUserSettingsWrapper(String ctiPort, String ctiUserPassword, String ctiUserPreference) {
            this.ctiPort = ctiPort;
            this.ctiUserPassword = ctiUserPassword;
            this.ctiUserPreference = ctiUserPreference;
        }
        
        public CTIUserSettingsWrapper(){}
    }
    
    @AuraEnabled
    public static String updateCRCallLog(String callNumber, String acceptTime, String startTalkTime) {
        try {
            System.debug('Call Number: ' +callNumber);
            
            String userId = UserInfo.getUserId();
            //callNumber = '8932473';
            List<CR_Call_Log__c> callLogs = [SELECT Id, Call_Type__c FROM CR_Call_Log__c WHERE Call_Number__c = :callNumber];
            System.debug('Call logs :'+callLogs);
            
            if (callLogs.size() > 0) {
                CR_Call_Log__c callLog = callLogs[0];
                
                // Convert ISO strings to Datetime using Salesforce DateTime methods
                if( String.isNotBlank(acceptTime) && String.isNotBlank(startTalkTime)) {
                    
                    Datetime acceptTimeISO = (DateTime)JSON.deserialize('"' + acceptTime + '"', DateTime.class);
                    Datetime starttalktimeISO = (DateTime)JSON.deserialize('"' + startTalkTime + '"', DateTime.class);
                    
                    //callLog.Call_Accepted_Time__c = acceptTimeISO;
                    //callLog.Talkstarttime__c = starttalktimeISO;
                    
                }
                callLog.Call_Type__c = 'Incoming Call';
                //callLog.User__c = userId;
                update callLog;
                System.debug('Updated call log: ' + callLog);
                return callLog.Id;
            } else {
                System.debug('---> Not Updated call log');
                return null;
            }
        } catch (Exception e) {
            System.debug('Error updating CR_Call_Log__c: ' + e.getMessage());
            return null;
        }
    }
    
    @AuraEnabled
    public static String updateCallEndTime(String callNumber, String talkEndTime, Boolean wasAnswered) {
        try {
            Integer length = callNumber.length();
            callNumber = length > 10 ? callNumber.substring(length - 10) : callNumber;
            System.debug('Updating end time - Number: ' + callNumber + ', End Time: ' + talkEndTime);
            System.debug('Was Call Answered: ' + wasAnswered);
            system.debug('callNumber'+callNumber);
            String recordId = '';
            if (callNumber != null && callNumber.length() >= 30) {
                // Assuming the 18-char ID starts at position 2 (index 1)
                recordId =  callNumber.substring(2, 20);
            }
            
            
            String userId = UserInfo.getUserId();
            CR_Call_Log__c parentCallLog = new CR_Call_Log__c();
            if(recordId != '' && recordId != null){
                parentCallLog = [SELECT Id, Call_Number__c,
                                 (SELECT Id, Agent__c, Call_Type__c, Call_Start_Time__c, 
                                  Call_End_Time__c, CallStatus__c ,Call_Accepted__c
                                  FROM Agent_Call_Log__r 
                                  WHERE Agent__c = :userId 
                                  ORDER BY CreatedDate DESC LIMIT 1)
                                 FROM CR_Call_Log__c 
                                 WHERE Id =: recordId 
                                 LIMIT 1];
            }else{
                parentCallLog = [SELECT Id, Call_Number__c,
                                 (SELECT Id, Agent__c, Call_Type__c, Call_Start_Time__c, 
                                  Call_End_Time__c, CallStatus__c ,Call_Accepted__c
                                  FROM Agent_Call_Log__r 
                                  WHERE Agent__c = :userId 
                                  ORDER BY CreatedDate DESC LIMIT 1)
                                 FROM CR_Call_Log__c 
                                 WHERE Call_Number__c =: callNumber 
                                 LIMIT 1];
            }
            
            
            
            if(parentCallLog == null || parentCallLog.Agent_Call_Log__r.isEmpty()) {
                System.debug('No Call Log or Agent Call Log found for number: ' + callNumber);
                return null;
            }
            
            // Get the most recent Agent Call Log
            string loggedAgent = UserInfo.getUserId();
            datetime dateNow = System.now();
            date dateToday = dateNow.date();
            AgentDailyActivity__c activityList = [SELECT Id FROM AgentDailyActivity__c WHERE 	Agent__c = :loggedAgent 
                                                  AND Date__c = :dateToday LIMIT 1];
            Agent_Call_Log__c agentLog = parentCallLog.Agent_Call_Log__r[0];
            
            if(String.isNotBlank(talkEndTime)) {
                try {
                    // Convert ISO string to Datetime
                    Datetime endTimeISO = (DateTime)JSON.deserialize('"' + talkEndTime + '"', DateTime.class);
                    System.debug('Converted End Time: ' + endTimeISO);
                    
                    // Update Agent Call Log
                    agentLog.Call_End_Time__c = endTimeISO;
                    if(wasAnswered){
                        //agentLog.Talk_End_Time__c = endTimeISO;
                    }
                    
                    // agentLog.CallStatus__c = 'Disconnected';
                    if(activityList!= Null){
                        agentLog.Agent_Daily_Activity__c =  activityList.Id; 
                    }
                    
                    update agentLog;
                    System.debug('Updated Agent Call Log: ' + agentLog);
                    
                    return parentCallLog.Id;
                    
                } catch(Exception e) {
                    System.debug('Error processing end time: ' + e.getMessage());
                    throw new AuraHandledException('Error processing end time: ' + e.getMessage());
                }
            } else {
                System.debug('Talk end time is blank');
                return null;
            }
            
        } catch(QueryException qe) {
            System.debug('Error finding Call Log: ' + qe.getMessage());
            throw new AuraHandledException('Call Log not found for number: ' + callNumber);
        } catch(Exception e) {
            System.debug('Error updating call end time: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error updating call end time: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static String updateCallStatus(String callNumber, String callStatus, String ringStartTime, String ringEndTime, String talkStartTime, Boolean isIncoming) {
        System.debug('isIncoming: ' + isIncoming);
        try {
            Integer length = callNumber.length();
            String recordId = '';
            
            if (callNumber != null && callNumber.length() >= 30) {
                // Assuming the 18-char ID starts at position 2 (index 1)
                recordId =  callNumber.substring(2, 20);
            }
            
            callNumber = length > 10 ? callNumber.substring(length - 10) : callNumber;
            System.debug('Processing call - Number: ' + callNumber + ', Status: ' + callStatus);
            System.debug('Ring Start: ' + ringStartTime + ', Ring End: ' + ringEndTime + ', Talk Start: ' + talkStartTime);
            
            String userId = UserInfo.getUserId();
            System.debug('Current UserId: ' + userId);
            
            // Get current call log
            CR_Call_Log__c callLog = new CR_Call_Log__c();
            
            if(recordId != '' && recordId != null){
                callLog = [SELECT Id, Call_Number__c, Call_Status__c,IVRCallRingTime__c 
                           FROM CR_Call_Log__c WHERE Id = :recordId ORDER BY CreatedDate DESC LIMIT 1];
            }else{
                callLog = [SELECT Id, Call_Number__c, Call_Status__c,IVRCallRingTime__c 
                           FROM CR_Call_Log__c WHERE Call_Number__c = :callNumber ORDER BY CreatedDate DESC LIMIT 1];
            }
            
            // Find existing agent log for this call
            List<Agent_Call_Log__c> existingLogs = [SELECT Id, CallStatus__c,Call_Accepted__c
                                                    FROM Agent_Call_Log__c 
                                                    WHERE Call_Log__c = :callLog.Id 
                                                    ORDER BY CreatedDate DESC 
                                                    LIMIT 1];
            
            // Create or update agent log
            Agent_Call_Log__c agentLog;
            if (!existingLogs.isEmpty() && callStatus != 'Ringing') {
                
                agentLog = existingLogs[0];
            } else {
                
                agentLog = new Agent_Call_Log__c();
                agentLog.Agent__c = userId;
                agentLog.Call_Log__c = callLog.Id;
                agentLog.Type__c = 'Call';
                agentLog.CallStatus__c = 'Ringing';
                
            }
            
            // Set ring start time if available
            if (String.isNotBlank(ringStartTime)) {
                //agentLog.Call_Ring_Start_Time__c = (DateTime)JSON.deserialize('"' + ringStartTime + '"', DateTime.class);
                // Update IVR ring time only if it's null or for incoming calls
                if (callLog.IVRCallRingTime__c == null || isIncoming) {
                    callLog.IVRCallRingTime__c = (DateTime)JSON.deserialize('"' + ringStartTime + '"', DateTime.class);
                }        
            }
            
            // Handle different call states
            if (callStatus == 'Ringing') {
                if (String.isNotBlank(ringStartTime)) {
                    agentLog.Call_Start_Time__c = (DateTime)JSON.deserialize('"' + ringStartTime + '"', DateTime.class);
                }
                //agentLog.Call_Start_Time__c = DateTime.Now();
                //agentLog.Call_Ring_Start_Time__c = DateTime.Now();
                agentLog.CallStatus__c = 'Ringing';
                agentLog.Call_Type__c = isIncoming ? 'Incoming Call' : 'Outgoing Call';
                callLog.Call_Status__c = 'Ringing';
                callLog.Trunk_View_Status__c = isIncoming ? 'RESERVE' : '' ; 
                
            }
            else if (callStatus == 'Accepted') {
                agentLog.Call_Accepted__c = true;
                agentLog.CallStatus__c = 'InProcess';
                agentLog.Call_Type__c = isIncoming ? 'Incoming Call' : 'Outgoing Call';
                callLog.Call_Status__c = 'InProcess';
                callLog.Trunk_View_Status__c = isIncoming ? 'TALK' : '' ;
                //agentLog.Call_Ring_End_Time__c = DateTime.Now();
                //agentLog.Talk_Start_Time__c = DateTime.Now();
                if (String.isNotBlank(ringEndTime)) {
                    //agentLog.Call_Ring_End_Time__c = (DateTime)JSON.deserialize('"' + ringEndTime + '"', DateTime.class);
                }
                if (String.isNotBlank(talkStartTime)) {
                    //agentLog.Talk_Start_Time__c = (DateTime)JSON.deserialize('"' + talkStartTime + '"', DateTime.class); 
                }
            }
            else if (callStatus == 'Missed') {
                agentLog.CallStatus__c = 'Disconnected';
                agentLog.Call_Type__c = 'Missed Call';
                callLog.Call_Status__c = 'Missed';
                //agentLog.Call_Ring_End_Time__c = DateTime.Now();
                if (String.isNotBlank(ringEndTime)) {
                    // agentLog.Call_Ring_End_Time__c = (DateTime)JSON.deserialize('"' + ringEndTime + '"', DateTime.class);
                }
                // Clear talk times for missed calls
                agentLog.Call_Start_Time__c = null;
                agentLog.Call_End_Time__c = null;
            }
            else if (callStatus == 'Disconnected') {
                agentLog.CallStatus__c = 'Disconnected';
                agentLog.Call_Type__c = isIncoming ? 'Incoming Call' : 'Outgoing Call';
                callLog.Call_Status__c = 'Disconnected';
                agentLog.Call_End_Time__c = DateTime.Now();
                /*if(agentLog.Call_Accepted__c){
agentLog.Talk_End_Time__c = DateTime.Now();
}*/
                //agentLog.Call_Ring_End_Time__c = DateTime.Now();
                if (String.isNotBlank(ringEndTime)) {
                    // agentLog.Call_Ring_End_Time__c = (DateTime)JSON.deserialize('"' + ringEndTime + '"', DateTime.class);
                }
                if (String.isNotBlank(talkStartTime)) {
                    agentLog.Call_Start_Time__c = (DateTime)JSON.deserialize('"' + talkStartTime + '"', DateTime.class);
                }
            }
            
            // Update both records
            update callLog;
            upsert agentLog;
            
            System.debug('Created/Updated Agent Call Log: ' + agentLog);
            return callLog.Id;
            
        } catch(QueryException qe) {
            System.debug('Call Log not found: ' + qe.getMessage() + ' : ' + qe.getStackTraceString());
            throw new AuraHandledException('Call Log not found for number: ' + callNumber);
        } catch(Exception e) {
            System.debug('Error processing call: ' + e.getMessage() + ' : ' + e.getStackTraceString());
            throw new AuraHandledException('Error processing call: ' + e.getMessage());
        }
    }
    
    
    
    
    @AuraEnabled
    public static String insertOutbountCall(String callNumber,String ringStartTime) {
        try {
            string loggedAgent = UserInfo.getUserId();
            datetime dateNow = System.now();
            date dateToday = dateNow.date();
            AgentDailyActivity__c activityList = [SELECT Id FROM AgentDailyActivity__c WHERE 	Agent__c = :loggedAgent 
                                                  AND Date__c = :dateToday LIMIT 1];
            System.debug('ringStartTime: ' + ringStartTime );
            datetime startTime = DateTime.Now();
            if (String.isNotBlank(ringStartTime)) {
                startTime = (DateTime)JSON.deserialize('"' + ringStartTime + '"', DateTime.class);
            } 
            String userId = UserInfo.getUserId();
            CR_Call_Log__c callLog = new CR_Call_Log__c();
            callLog.Agent__c = userId;
            callLog.Call_Number__c = callNumber;
            callLog.CallStartTime__c  = startTime;
            callLog.CLI__c = callNumber;
            callLog.Call_Type__c = 'Outgoing Call';
            callLog.Type__c = 'Agent Call';
            Insert callLog;
            
            
           // Case existingCase = createCase(callNumber, callLog.Id,false);
            
            
            Agent_Call_Log__c agentLog = new Agent_Call_Log__c();
            agentLog.Call_Log__c = callLog.Id;
            agentLog.CallNumber__c = callNumber;
            agentLog.Agent__c = userId;
            //agentLog.CallStatus__c = 'Ringing';
            agentLog.Call_Type__c = 'Outgoing Call';
            agentLog.Type__c = 'Dial';
            //agentLog.Type__c ='Call';
            agentLog.Call_Start_Time__c = startTime;
            if(activityList!= Null){
                agentLog.Agent_Daily_Activity__c =  activityList.Id; 
            }
            Insert agentLog;
            updatePreviousAgentCallLog();
            
            
            
            System.debug('Call log Inserted successfully - ID: ' + callLog.Id );
            return callLog.Id;
            
            
        } catch (Exception e) {
            System.debug('Error updating call status: ' + e.getMessage()+e.getStackTraceString()  );
            throw new AuraHandledException('Error updating call status: ' + e.getMessage());
        }
    }
    public static void updatePreviousAgentCallLog() {
        try{
            System.debug('updatePreviousAgentCallLog: '  );
            string loggedAgent = UserInfo.getUserId();
            datetime dateNow = System.now();
            date dateToday = dateNow.date();
            List<Agent_Call_Log__c> agentList = new List<Agent_Call_Log__c>();
            
            List<Agent_Call_Log__c>  checkagent = [SELECT Id,Call_End_Time__c,Type__c,Call_Log__c,Call_Type__c FROM Agent_Call_Log__c WHERE 
                                                   Agent__c = : loggedAgent AND DAY_ONLY(CreatedDate) = : dateToday AND Type__c != 'Dial'
                                                   ORDER BY CreatedDate DESC LIMIT 1 ] ;
            System.debug('checkagent: '+checkagent  );
            if(!checkagent.IsEmpty() && checkagent[0].Call_End_Time__c == Null){
                checkagent[0].Call_End_Time__c = dateNow;
                agentList.add(checkagent[0]);
                update agentList;
            }
            System.debug('agentList: '+agentList  );
            
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            System.debug('Error updating call status: ' + e.getMessage()+e.getStackTraceString()  );
            //throw new AuraHandledException('Error updating call status: ' + e.getMessage());
        }
    }
    /*@AuraEnabled
public static String updateHoldTime(String callNumber, String holdStartTime, String holdEndTime, Boolean isHoldStart,Integer holdCount) {
try {
System.debug('Updating hold times for number: ' + callNumber);
System.debug('Hold Start Time: ' + holdStartTime);
System.debug('Hold End Time: ' + holdEndTime);

// Get current call log
CR_Call_Log__c callLog = [SELECT Id, Call_Number__c 
FROM CR_Call_Log__c 
WHERE Call_Number__c = :callNumber 
ORDER BY CreatedDate DESC 
LIMIT 1];

// Find existing agent log
List<Agent_Call_Log__c> existingLogs = [SELECT Id, CallStatus__c,
Call_Hold_Start__c, Call_Hold_End__c,TotalHoldDuration__c,GrandTotalHoldTime__c
FROM Agent_Call_Log__c 
WHERE Call_Log__c = :callLog.Id 
ORDER BY CreatedDate DESC 
LIMIT 1];

if (!existingLogs.isEmpty()) {
Agent_Call_Log__c agentLog = existingLogs[0];

agentLog.NumberofHold__c = holdCount;

if (isHoldStart && String.isNotBlank(holdStartTime)) {
// Convert ISO string to Datetime for hold start
agentLog.Call_Hold_Start__c = (DateTime)JSON.deserialize('"' + holdStartTime + '"', DateTime.class);
//agentLog.CallStatus__c = 'OnHold';
} else if (!isHoldStart && String.isNotBlank(holdEndTime)) {
// Convert ISO string to Datetime for hold end
if (String.isNotBlank(holdStartTime)) {
agentLog.Call_Hold_Start__c = (DateTime)JSON.deserialize('"' + holdStartTime + '"', DateTime.class);
}
agentLog.Call_Hold_End__c = (DateTime)JSON.deserialize('"' + holdEndTime + '"', DateTime.class);
//agentLog.CallStatus__c = 'InProcess';
}

String totalHoldTime = agentLog.TotalHoldDuration__c;
String grandTotal = agentLog.GrandTotalHoldTime__c;

List<String> timeParts = totalHoldTime.split(':');
List<String> grandTotalParts = String.isNotBlank(grandTotal) ? grandTotal.split(':') : new List<String>{'00','00','00'};

// Convert both times to seconds
Integer totalSeconds = (Integer.valueOf(timeParts[0]) * 3600) + 
(Integer.valueOf(timeParts[1]) * 60) + 
Integer.valueOf(timeParts[2]);

Integer grandTotalSeconds = (Integer.valueOf(grandTotalParts[0]) * 3600) + 
(Integer.valueOf(grandTotalParts[1]) * 60) + 
Integer.valueOf(grandTotalParts[2]);

// Add them together
Integer newTotalSeconds = totalSeconds + grandTotalSeconds;

// Convert back to HH:MM:SS
Integer hours = newTotalSeconds / 3600;
Integer minutes = (Math.mod(newTotalSeconds, 3600)) / 60;
Integer seconds = Math.mod(newTotalSeconds, 60);
agentLog.GrandTotalHoldTime__c = String.format('{0}:{1}:{2}', new List<String>{
String.valueOf(hours).leftPad(2, '0'),
String.valueOf(minutes).leftPad(2, '0'),
String.valueOf(seconds).leftPad(2, '0')
});

update agentLog;
System.debug('Updated Agent Call Log hold times successfully');
return callLog.Id;
}

return null;

} catch(Exception e) {
System.debug('Error updating hold times: ' + e.getMessage());
System.debug('Stack trace: ' + e.getStackTraceString());
throw new AuraHandledException('Error updating hold times: ' + e.getMessage());
}
}
*/
    @AuraEnabled
    public static Map<String, Object> updateAgentExtensionStatus(String statusCode, String agentId, String serviceId) {
        System.debug('Extension Status Update Response: ' + statusCode +','  +agentId +',' +serviceId);
        try {
            // Call the method from CR_KfintechApiController
            
            Map<String, Object> response = new Map<String, Object>();
            //response = CR_KfintechApiController.agentExtensionStatusAPII(statusCode,agentId,serviceId);
            //Map<String, Object> response = CR_KfintechApiController.agentExtensionStatusAPI(statusCode,agentId,serviceId);
            System.debug('Extension Status Update Response: ' + statusCode +','  +agentId +',' +serviceId);        
            
            System.debug('Extension Status Update Response: ' + response);
            
            return response;
        } catch (Exception e) {
            System.debug('Error updating agent extension status: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error updating agent extension status: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static String fetchCallerTypeandLanguage(String callNumber) {
        try {
            System.debug('Searching callNumber: ' + callNumber);
            
            // Query the most recent call log for the given number created today
            List<CR_Call_Log__c> callLogs = [
                SELECT Id,IVR_Language__c, Caller_Type__c
                FROM CR_Call_Log__c
                WHERE CreatedDate = TODAY
                AND Call_Number__c = :callNumber
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            
            // Initialize result
            String result = '';
            
            if (!callLogs.isEmpty()) {
                CR_Call_Log__c callLog = callLogs[0];
                String lang = callLog.IVR_Language__c;
                String callerType = callLog.Caller_Type__c;
                
                // Build response
                if (String.isNotBlank(lang) && String.isNotBlank(callerType)) {
                    result = lang + ' / ' + callerType;
                } else if (String.isNotBlank(lang)) {
                    result = lang;
                } else if (String.isNotBlank(callerType)) {
                    result = callerType;
                }
            }
            System.debug('result: ' + result);
            return result;
            
        } catch (Exception e) {
            System.debug('Exception in fetchCallerTypeandLanguage: ' + e.getMessage() + e.getStackTraceString());
            return '';
        }
    }
    
    public static String normalizePhone(String phone) {
        phone = phone.replaceAll('[^0-9]', '');
        if (phone.startsWith('91') && phone.length() > 10) {
            phone = phone.substring(2);
        }
        return phone;
    }
    @AuraEnabled
    public static String createAgentStatusLog(String callNumber,String callStatus,String dateTimeToUpdate,Boolean isIncoming){
        try{  
            System.debug('isIncoming: ' + isIncoming);
            System.debug('callNumber: ' + callNumber + ', callStatus: ' + callStatus + ', dateTimeToUpdate: ' + dateTimeToUpdate);
            Integer length = callNumber.length();
            String recordId = '';
            
            if (callNumber != null && callNumber.length() >= 30) {
                recordId =  callNumber.substring(2, 20);
            } 
            callNumber = length > 10 ? callNumber.substring(length - 10) : callNumber;
            System.debug('Processing call - Number: ' + callNumber + ', Status: ' + callStatus);
            
            datetime dateNow = System.now();
            if (String.isNotBlank(dateTimeToUpdate)) {
                dateNow = (DateTime)JSON.deserialize('"' + dateTimeToUpdate + '"', DateTime.class);
            } 
            date dateToday = System.now().date();
            system.debug('dateNow'+dateNow);            
            String loggedAgent = UserInfo.getUserId();
            System.debug('Current UserId: ' + loggedAgent);
            
            // Get current call log
            CR_Call_Log__c callLog = new CR_Call_Log__c();
            List<CR_Call_Log__c> callLogList = new List<CR_Call_Log__c> ();
            //callNumber='4009';
            if(recordId != '' && recordId != null){
                callLogList = [SELECT Id, Call_Number__c, Call_Status__c,Type__c,Call_Type__c ,Call_Answered__c
                           FROM CR_Call_Log__c WHERE Id = :recordId ORDER BY CreatedDate DESC LIMIT 1];
            }else{
                callLogList = [SELECT Id, Call_Number__c, Call_Status__c,IVRCallRingTime__c ,Type__c,Call_Type__c ,Call_Answered__c
                           FROM CR_Call_Log__c WHERE Call_Number__c = :callNumber ORDER BY CreatedDate DESC LIMIT 1];
            }
            System.debug('callLogList::'+callLogList);
            if(callLogList != null && callLogList.size() > 0){
                callLog = callLogList[0];
            }else{
                callLog.Call_Number__c = callNumber;
                callLog.Agent__c = loggedAgent;
                callLog.Type__c = 'Agent Call';
                callLog.CallStartTime__c = dateNow;
            }
            System.debug('callLog1111::'+callLog);
            String agentType ='';
            String agentStatus ='';
            if (callStatus == 'Ringing') {
                agentType = 'Reserve';
                agentStatus = 'Ringing';
                callLog.Call_Type__c =  isIncoming ? 'Incoming Call' : 'Outgoing Call';
                callLog.Trunk_View_Status__c = isIncoming ? 'RESERVE' : '' ;
                callLog.Call_Status__c = 'Ringing';
                callLog.Agent__c = loggedAgent;
            }else if(callStatus == 'Accepted'){
                agentType = 'Talk';
                agentStatus = 'InProcess';
                callLog.Call_Type__c =  isIncoming ? 'Incoming Call' : 'Outgoing Call';
                callLog.Trunk_View_Status__c = isIncoming ? 'TALK' : '' ;
                callLog.Call_Status__c = 'InProcess';
                callLog.Call_Answered__c = true;
                callLog.Agent__c = loggedAgent;
                callLog.Type__c = 'Agent Call';
                
            }else if (callStatus == 'Missed') {
                agentStatus = 'Disconnected';
                callLog.Call_Type__c = 'Missed Call';
                callLog.Trunk_View_Status__c = isIncoming ? 'Missed' : '';
                callLog.Call_Status__c = 'Missed';
                callLog.Agent__c = loggedAgent;
                
            }else if(callStatus == 'Disconnected'){
                agentStatus = 'Disconnected';
                callLog.Call_Status__c = 'Disconnected';
                callLog.Trunk_View_Status__c = isIncoming ? 'Disconnected' : '';
                if(!isIncoming){
                    callLog.CallEndTime__c  = dateNow;
                }
                callLog.Type__c = 'Agent Call';
            } else if (callStatus == 'Hold') {
                agentType = 'Hold';
                agentStatus = 'Hold';
                callLog.Trunk_View_Status__c = isIncoming ? 'Hold' : '' ;
                callLog.Call_Status__c = 'OnHold';
                callLog.Agent__c = loggedAgent;
            }else if (callStatus == 'UnHold') {
                agentType = 'Talk';
                agentStatus = 'InProcess';
                callLog.Trunk_View_Status__c = isIncoming ? 'TALK' : '' ;
                callLog.Call_Status__c = 'InProcess';
            }
            if(callLog != null ){
                upsert callLog ;  
            }
            System.debug('callLog::'+callLog);
            List<AgentDailyActivity__c> activityList = new List<AgentDailyActivity__c>();
            activityList = [SELECT Id FROM AgentDailyActivity__c WHERE 	Agent__c = :loggedAgent 
                            AND Date__c = :dateToday  ORDER BY CreatedDate DESC LIMIT 1 ];
            String agentActivityId = null;
            if(!activityList.IsEmpty()){
                agentActivityId = activityList[0].Id;
            }
            List<Agent_Call_Log__c> agentList = new List<Agent_Call_Log__c>();
            
            List<Agent_Call_Log__c>  checkagent = [SELECT Id,Call_Start_Time__c,Call_End_Time__c,Type__c,Agent_Daily_Activity__c,Call_Type__c 
                                                   FROM Agent_Call_Log__c WHERE 
                                                   Call_Log__c = :callLog.Id   ORDER BY CreatedDate DESC LIMIT 1 ] ;
            
            if(!checkagent.IsEmpty() && checkagent[0].Call_End_Time__c == Null){
                checkagent[0].Call_End_Time__c = dateNow;
                agentList.add(checkagent[0]);
            }
            if(agentType != ''){
                //insert Agent call Log
                Agent_Call_Log__c agentLog = new Agent_Call_Log__c();
                agentLog.Type__c =agentType;
                agentLog.Call_Start_Time__c= dateNow;
                agentLog.Call_Type__c = isIncoming ? 'Incoming Call' : 'Outgoing Call';
                if (callStatus == 'Missed') {
                    agentLog.Call_Type__c = 'Missed Call';
                }
                //agentLog.CallStatus__c= agentStatus;
                agentLog.Call_Log__c = callLog.Id;
                agentLog.Agent__c =loggedAgent;
                agentLog.Agent_Daily_Activity__c = agentActivityId;
                agentList.add(agentLog);
            }
            
            
            
            //Insert agent call Log
            Upsert agentList;
             System.debug('agentList::'+agentList);
            Case existingCase = new Case();
            if(callStatus == 'Accepted' && isIncoming ){             
                existingCase = createCase(callNumber, callLog.Id,true);
                System.debug('existingCase::'+existingCase);
                if(existingCase != null && existingCase.Id != null){
                    return existingCase.Id;
                }     
            }
            return null;
            
        } catch(QueryException qe) {
            System.debug('createAgentStatusLog Call Log not found: ' + qe.getMessage() + ' : ' + qe.getStackTraceString());
            CR_HandleCustomException.LogException(qe, callNumber);
            //System.enqueueJob(new CR_LogExceptionQueueable('SoftphoneController','createAgentStatusLog',qe.getStackTraceString(),qe.getMessage(),qe.getTypeName(), qe.getLineNumber(),callNumber));
            //throw new AuraHandledException('createAgentStatusLog Call Log not found for number: ' + callNumber);
            return 'ERROR';
        } catch(Exception e) {
            System.debug(' createAgentStatusLog Error processing call: ' + e.getMessage() + ' : ' + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, callNumber);
            //System.enqueueJob(new CR_LogExceptionQueueable('SoftphoneController','createAgentStatusLog',e.getStackTraceString(),e.getMessage(),e.getTypeName(),e.getLineNumber(),callNumber));
            //throw new AuraHandledException('createAgentStatusLog Error processing call: ' + e.getMessage());
            return 'ERROR';
        }
    }
    
    @AuraEnabled
    public static String getExistingCase(String callNumber) {
        Integer length = callNumber.length();
        String recordId = '';
        
        if (callNumber != null && callNumber.length() >= 30) {
            recordId =  callNumber.substring(2, 20);
        } 
        callNumber = length > 10 ? callNumber.substring(length - 10) : callNumber;
        
        if (String.isNotBlank(callNumber)) {
            List<Case> cases = new List<Case>();
            if(recordId != '' && recordId != null){
                cases = [SELECT Id FROM Case WHERE CR_Call_Log__c = :recordId  Order By CreatedDate Desc  LIMIT 1];
            }else{
                cases = [SELECT Id FROM Case WHERE CR_CallNumber__c = :callNumber  Order By CreatedDate Desc  LIMIT 1];
            }
            
            System.debug('getExistingCase::'+callNumber+'::'+cases);
            if (!cases.isEmpty()) {
                return cases[0].Id;
            }
        }
        return null;
    }
    public static Case getExistingCaseRecord(String callNumber) {
        System.debug('getExistingCase::'+callNumber);
        if (String.isNotBlank(callNumber)) {
            List<Case> cases = [SELECT Id FROM Case WHERE CR_CallNumber__c = :callNumber Order By CreatedDate Desc LIMIT 1];
            System.debug('getExistingCaseRecord::'+callNumber+'::'+cases);
            if (!cases.isEmpty()) {
                return cases[0];
            }
        }
        return null;
    }
    
    public static Case createCase(String callNumber, String callLogId,Boolean isIncoming){
        Case existingCase = getExistingCaseRecord(callNumber);
        if(existingCase == null){
            String recordtypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('IVR').getRecordTypeId();
            CR_Call_Log__c callLog  = [Select Id,Name,Contact__c,Menu_Traversal__c,Folio_Number__c,
                                       Caller_Type__c,CLI__c,Call_Number__c,DNI__c
                                       From CR_Call_Log__c Where Id = :callLogId Limit 1 ];
            String subject = isIncoming?'Inbound Call - ' +callLog.CLI__c:'Outound Call - ' +callLog.CLI__c;
            String callerType = String.isBlank(callLog.Caller_Type__c) ? 
                (callLog.Caller_Type__c != null && callLog.Caller_Type__c.contains('CRMF DIST') ? 'Distributor' : 'Investor') : 
            callLog.Caller_Type__c;
            Case newCase = new Case(
                Origin = 'Phone',
                RecordTypeId = recordtypeId,
                ContactId =callLog.Contact__c,
                Description = subject,
                Status = 'Assigned',
                CR_Folio_Number__c = callLog.Folio_Number__c,
                CR_CLI__c = callLog.CLI__c,
                CR_CallNumber__c = callLog.Call_Number__c,
                OwnerId = UserInfo.getUserId(),
                Subject = subject,
                CR_Call_Log__c = callLogId
            );
            Insert newCase;
            
            if(newCase.id!=Null){
                CR_KfintechApiController.SendCaseDetailsToKBOLT(newCase.id);
            }
            return newCase;
        }else{
            return existingCase;
        }
        
    }
    @AuraEnabled
    public static Case createCaseFromCallLog(String callLogid){
        String recordtypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('IVR').getRecordTypeId();

        CR_Call_Log__c callLog  = [Select Id,Name,Contact__c,Menu_Traversal__c,Folio_Number__c,
                                   Caller_Type__c,CLI__c,Call_Number__c,Call_Type__c
                                   From CR_Call_Log__c Where Id = :callLogId Limit 1 ];
        String subject = (callLog.Call_Type__c == 'Incoming Call') 
            ? 'Inbound Call - ' + callLog.CLI__c 
            : (callLog.Call_Type__c == 'Outgoing Call') 
        ? 'Outbound Call - ' + callLog.CLI__c 
            : 'Call Center Case - ' + callLog.CLI__c;
        
        Case newCase = new Case(
            Origin = 'Phone',
            RecordTypeId = recordtypeId,
            ContactId =callLog.Contact__c,
            Description = subject,
            Status = 'Assigned',
            CR_Type_of_Callers__c = callLog.Caller_Type__c,
            CR_Folio_Number__c = callLog.Folio_Number__c,
            CR_CLI__c = callLog.CLI__c,
            CR_CallNumber__c = callLog.Call_Number__c,
            OwnerId = UserInfo.getUserId(),
            Subject = subject,
            CR_Call_Log__c = callLogId
        );
        Insert newCase;
        if(newCase.id!=Null){
            CR_KfintechApiController.SendCaseDetailsToKBOLT(newCase.id);
        }
        return newCase;
        
        
    }
}