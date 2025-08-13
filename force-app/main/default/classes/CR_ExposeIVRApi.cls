@RestResource(urlMapping='/insertIvrDataToSf/*')
global class CR_ExposeIVRApi {
    global static String nullDateValue = '1900-01-01 00:00:00';
    // Allowed values
    private static Set<String> allowedSubjects = new Set<String>();
    private static Set<String> validLanguages = new Set<String>();
    private static Map<String, String> callerTypeMap = new Map<String, String>();
    private static Map<String, Integer> csatToScoreMap = new Map<String, Integer>();
    
    @HttpPost
    global static String saveIvrData() {
        
        Map<String, Object> logData = new Map<String, Object>();
        logData.put('logData','IVR Logs');
        logData.put('method','CR_ExposeIVRApi.saveIvrData');
        String jsonData;
        
        try {
            loadConfigSettings();
            RestRequest req = RestContext.request;
            jsonData = CR_Utility.DecodingUtility(req.requestBody.toString());
            logData.put('request', jsonData);
            
            List<requestWrapper> reqDataList = jsonData.startsWith('[')
                ? (List<requestWrapper>) JSON.deserialize(jsonData, List<requestWrapper>.class)
                : new List<requestWrapper>{(requestWrapper) JSON.deserialize(jsonData, requestWrapper.class)};
                    
                    Set<String> panNumbers = new Set<String>();
            Set<String> phoneNumbers = new Set<String>();
            for (requestWrapper ivrReq : reqDataList){
                panNumbers.add(ivrReq.panNumber);
                phoneNumbers.add(ivrReq.cli);
            } 
            List<Case> casesToInsert = new List<Case>();
            Boolean isCaseUpdated = false;
            
            String recordtypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('IVR').getRecordTypeId();
            CR_Call_Log__c vcRec = getLatestCallLog(reqDataList[0].call_number.trim(),reqDataList[0].recId.trim(), logData);
            Case existingCase = new Case();
            if(vcRec != null && vcRec.CLI__c != null){
                phoneNumbers.add(vcRec.CLI__c);
                existingCase = getExistingCase(vcRec.Id);
            }
            System.debug('phoneNumbers:::'+phoneNumbers);
            //Map<String, Id> phoneToAccountIdMap = getAccountDetailsofCase(panNumbers);
            Map<String, Id> phoneToContactIdMap = getContactDetailsofCase(phoneNumbers);
            System.debug('phoneToContactIdMap:::'+phoneToContactIdMap);
            List<String> agentFoundExtensionList = new List<String>();
            for (requestWrapper reqData : reqDataList) {
                String subjectUpper = reqData.subject != null ? reqData.subject.toUpperCase() : '';
                String descriptionUpper = reqData.description != null ? reqData.description.toUpperCase() : '';
                vcRec.CLI__c =  subjectUpper.contains('DIAL')?vcRec.CLI__c:reqData.cli;	
                //String accId = phoneToAccountIdMap.get(reqData.panNumber);
                String conId = phoneToContactIdMap.get(normalizePhone(vcRec.CLI__c));
                
                vcRec.FromPhoneNumber__c = reqData.cli;
                vcRec.DNI__c = reqData.dni;
                vcRec.Call_Number__c = reqData.call_number.trim();
                //vcRec.Investor__c = accId;
                vcRec.Contact__c = conId;
                vcRec.CallStartTime__c = parseDate(reqData.callstarttime);
                vcRec.callEndTime__c = parseDate(reqData.callDisconnectTime);
                vcRec.CR_CallWaitTIme__c = parseDate(reqData.callWaitTime);
                vcRec.IVRCallRingTime__c = parseDate(reqData.callRingTime);
                vcRec.IVRCallAnsweredTime__c = parseDate(reqData.callAnsweredTime);
                vcRec.Folio_Number__c = reqData.folioNumber;
                vcRec.IH_Number__c = reqData.ihNumber;
                
                if(vcRec.IVRCallRingTime__c != null && vcRec.IVRCallAnsweredTime__c != null){
                    Long durationInSeconds = (vcRec.IVRCallAnsweredTime__c.getTime() - vcRec.IVRCallRingTime__c.getTime()) / 1000;
                    // Check if duration is within 20 seconds
                    vcRec.Answered_within_20_seconds__c = durationInSeconds <= 20;
                    vcRec.Ring_Time__c = durationInSeconds;
                }
                if(vcRec.callEndTime__c != null && vcRec.IVRCallAnsweredTime__c != null){
                    Long durationInSeconds = (vcRec.callEndTime__c.getTime() - vcRec.IVRCallAnsweredTime__c.getTime()) / 1000;
                    vcRec.Talk_Time__c = durationInSeconds;
                }
                
                
                // Set IVR Language from valid list
                //vcRec.IVR_Language__c = null;
                for (String lang : validLanguages) {
                    if (descriptionUpper.contains(lang)) {
                        vcRec.IVR_Language__c = lang.capitalize(); // Salesforce uses Pascal case usually
                        break;
                    }
                }
                // Set Caller Type
                if(String.isNotBlank(reqData.typeofCaller)){
                    vcRec.Caller_Type__c = callerTypeMap.get(reqData.typeofCaller?.toUpperCase());
                }else{
                    vcRec.Caller_Type__c = vcRec.DNI__c.contains('CRMF DIST') ? 'Distributor':'Investor';
                }
                
                
                // Subject/Call Type decisions
                if (subjectUpper.contains('AGENT') || subjectUpper.contains('DIAL')){
                    vcRec.Type__c = 'Agent Call';
                    //vcRec.Call_Type__c = 'Incoming Call'; 
                }else if (!descriptionUpper.contains('AGENT') 
                          && !listContainsChecker(subjectUpper, csatToScoreMap.keySet()) 
                          && vcRec.Type__c != 'Agent Call'){
                              vcRec.Type__c = 'IVR';
                              vcRec.Call_Type__c = 'IVR'; 
                          } 
                System.debug('csatToScoreMap.keySet()::'+csatToScoreMap.keySet());
                // Feedback logic
                if (listContainsChecker(subjectUpper, csatToScoreMap.keySet())) {
                    vcRec.Trunk_View_Status__c = 'Feedback';
                    vcRec.CSAT__c = reqData.csat;
                    vcRec.CSAT_Score__c = csatToScoreMap.get(reqData.csat);
                    System.debug('CSAT_Score__c::'+vcRec.CSAT_Score__c);
                    if(vcRec.CSAT_Score__c != null){
                        if(vcRec.CSAT_Score__c == 5 || vcRec.CSAT_Score__c == 4){
                            vcRec.Rating_CSAT__c = 'Good';
                        }else if(vcRec.CSAT_Score__c == 3 ){
                            vcRec.Rating_CSAT__c = 'Average';
                        }else if(vcRec.CSAT_Score__c == 2 || vcRec.CSAT_Score__c == 1){
                            vcRec.Rating_CSAT__c = 'Poor';
                        }
                        
                    }
                } else {    
                    if (String.isNotBlank(reqData.description)) {
                        vcRec.Menu_Traversal__c = reqData.description.length() > 250 
                            ? reqData.description.substring(0, 250) 
                            : reqData.description;
                        vcRec.Menu_Traversal_Full__c = reqData.description;
                    }
                    /*if (subjectUpper.contains('RING')) {
vcRec.Trunk_View_Status__c = 'RESERVE';
}else if (subjectUpper.contains('TALK')){
vcRec.Trunk_View_Status__c = 'TALK';
}else{
if (vcRec.Trunk_View_Status__c == 'RESERVE' || vcRec.Trunk_View_Status__c == 'TALK') {
if (subjectUpper.contains('END')) {
vcRec.Trunk_View_Status__c = reqData.subject;
} 
}else{
if (subjectUpper.contains('END')) {
vcRec.Trunk_View_Status__c = 'END';
} else{
vcRec.Trunk_View_Status__c = reqData.subject;
}

}
}
if(subjectUpper.contains('DIAL')){
vcRec.Trunk_View_Status__c = '';
}*/
                    String newStatus;
                    
                    if (subjectUpper.contains('DIAL')) {
                        newStatus = '';
                    } else if (subjectUpper.contains('RING')) {
                        newStatus = 'RESERVE';
                    } else if (subjectUpper.contains('TALK')) {
                        newStatus = 'TALK';
                    } else {
                        if (vcRec.Trunk_View_Status__c == 'RESERVE' || vcRec.Trunk_View_Status__c == 'TALK') {
                            if (subjectUpper.contains('END')){
                                newStatus = reqData.subject;
                            }  
                        } else {
                            if (subjectUpper.contains('END')) {
                                newStatus = 'END';
                            } else{
                                newStatus = reqData.subject;
                            }
                        }
                    }      
                    vcRec.Trunk_View_Status__c = newStatus;
                }
                
                
                // Abandoned call condition
                if (subjectUpper.contains('END') && vcRec.Type__c == 'Agent Call') { 
                    if(vcRec.IVRCallAnsweredTime__c == null){
                        vcRec.Abandoned_Call__c = vcRec.Agent_Call_Log__r.isEmpty();
                        vcRec.Call_Type__c = vcRec.Abandoned_Call__c ? 'Abandoned Call': vcRec.Call_Type__c;
                    }else{
                        if(!descriptionUpper.contains('DIAL')){
                            vcRec.Abandoned_Call__c = false;
                            vcRec.Call_Type__c = 'Incoming Call';
                            vcRec.Call_Answered__c = true;
                        }
                    }
                    if(vcRec.IVRCallRingTime__c != null && vcRec.IVRCallAnsweredTime__c == null ){
                        vcRec.Call_Type__c = 'Missed Call';
                    }
                }
                if(descriptionUpper.contains('CBSUCCESS')){
                    vcRec.Callback__c = true;
                    vcRec.Call_Type__c = 'Callback';
                    vcRec.Abandoned_Call__c = false;
                }
                if(subjectUpper.contains('AGENTFOUND')){
                    Integer index = subjectUpper.indexOf('AGENTFOUND');
                    if (index > 0) {
                        String extension = subjectUpper.substring(0, index);
                        agentFoundExtensionList.add(extension.trim());
                    }
                }
                // Only create case if subject contains allowed keywords
                if (listContainsChecker(subjectUpper, allowedSubjects)) {
                    String ivrServices = '';
                    vcRec.IVR_Enquiry__c = ivrServices+reqData.subject;
                    if(existingCase == null){   
                    }
                }
                
                if (subjectUpper.contains('AGENT')) {   
                }  
            }
            upsert vcRec;
            
            try {
                if (!agentFoundExtensionList.isEmpty()) {
                    System.debug('agentFoundExtensionList: ' + agentFoundExtensionList);
                    
                    List<User> userList = [
                        SELECT Id, Username, CTI_Port__c
                        FROM User
                        WHERE CTI_Port__c IN :agentFoundExtensionList
                    ];
                    AgentDailyActivity__c activityList = [SELECT Id FROM AgentDailyActivity__c WHERE 	Agent__c = :userList 
                                                  AND Date__c = Today LIMIT 1];
                    if (!userList.isEmpty()) {
                        List<Agent_Call_Log__c> agentLogs = new List<Agent_Call_Log__c>();
                        DateTime dateNow = System.now();
                        
                        for (User agent : userList) {
                            agentLogs.add(new Agent_Call_Log__c(
                                Type__c = 'IDLE - RESERVE',
                                Call_Start_Time__c = dateNow,
                                Call_End_Time__c = dateNow.addSeconds(20),
                                Call_Type__c = vcRec.Call_Type__c,
                                Call_Log__c = vcRec.Id,
                                Agent__c = agent.Id
                            ));
                        }
                        
                        insert agentLogs;
                    }
                }
            } catch (Exception e) {
                System.debug('AgentFound Error: ' + e.getMessage() + e.getStackTraceString());
                CR_HandleCustomException.LogException(e, null);
            }
            
            
            if (!casesToInsert.isEmpty()) {
                casesToInsert[0].CR_Call_Log__c = vcRec.Id;
                upsert casesToInsert;
            }
            
        } catch (Exception e) {
            logData.put('response', e.getMessage() + e.getStackTraceString());
            CR_Utility.createApiLogsAsync(JSON.serialize(logData));
            
            responseWrapper errorResponse = new responseWrapper(1, 'Error: ' + e.getMessage());
            return CR_Utility.EncodingUtility(JSON.serialize(errorResponse));
        }
        
        responseWrapper successResponse = new responseWrapper(0, 'Success');
        logData.put('response', JSON.serialize(successResponse));
        CR_Utility.createApiLogsAsync(JSON.serialize(logData));
        
        return CR_Utility.EncodingUtility(JSON.serialize(successResponse));
    }
    
    private static DateTime parseDate(String input) {
        return (input != null && input != nullDateValue) ? DateTime.valueOf(input) : null;
    }
    
    private static Boolean listContainsChecker(String text, Set<String> matchList) {
        if (String.isBlank(text)) return false;
        text = text.toLowerCase();
        for (String item : matchList) {
            if (text.contains(item.toLowerCase())) return true;
        }
        return false;
    }
    
    private static CR_Call_Log__c getLatestCallLog(String callNumber,String recordId, Map<String, Object> logData) {
        try {
            List<CR_Call_Log__c> logs = new List<CR_Call_Log__c>();
            if(recordId != null && recordId != ''){
                logs = [
                    SELECT Id, Name, CallEndTime__c, CLI__c, Type__c,Call_Type__c, CallStartTime__c,IVR_Enquiry__c,Caller_Type__c,
                    FromPhoneNumber__c, Call_Number__c, DNI__c, CR_CallWaitTIme__c,Trunk_View_Status__c,Folio_Number__c,IVRCallAnsweredTime__c,
                    Answered_within_20_seconds__c,
                    IVRCallRingTime__c, (SELECT Id FROM Agent_Call_Log__r)
                    FROM CR_Call_Log__c
                    WHERE Id = :recordId
                    ORDER BY CreatedDate DESC
                    LIMIT 1
                ];
            }else{
                logs = [
                    SELECT Id, Name, CallEndTime__c, CLI__c, Type__c,Call_Type__c, CallStartTime__c,IVR_Enquiry__c,Caller_Type__c,
                    FromPhoneNumber__c, Call_Number__c, DNI__c, CR_CallWaitTIme__c,Trunk_View_Status__c,Folio_Number__c,IVRCallAnsweredTime__c,
                    Answered_within_20_seconds__c,
                    IVRCallRingTime__c, (SELECT Id FROM Agent_Call_Log__r)
                    FROM CR_Call_Log__c
                    WHERE Call_Number__c = :callNumber
                    ORDER BY CreatedDate DESC
                    LIMIT 1
                ];
            }
            System.debug('recordId::'+recordId);
            System.debug('callNumber::'+callNumber);
            System.debug('getLatestCallLog::'+logs);
            return logs.isEmpty() ? new CR_Call_Log__c() : logs[0];
        } catch (Exception e) {
            logData.put('response', e.getMessage() + e.getStackTraceString());
            CR_Utility.createApiLogsAsync(Json.serialize(logData));
            return new CR_Call_Log__c();
        }
    }
    public static Case getExistingCase(String callLogId) {
        if (String.isNotBlank(callLogId)) {
            List<Case> cases = [SELECT Id FROM Case WHERE CR_Call_Log__c = :callLogId LIMIT 1];
            if (!cases.isEmpty()) {
                return cases[0];
            }
        }
        return null;
    }
    
    public class responseWrapper {
        public Integer statusCode;
        public String statusMessage;
        public responseWrapper() {}
        public responseWrapper(Integer code, String message) {
            this.statusCode = code;
            this.statusMessage = message;
        }
    }
    
    global class requestWrapper {
        webservice String category, status, phone, cli, dni, callstarttime,
            callWaitTime, callRingTime,callAnsweredTime, callDisconnectTime,
            description, subject, name, folioNumber, panNumber,ihNumber,
            call_number, typeofCaller, recId, csat;
    }
    
    /*public static Map<String, Id> getAccountDetailsofCase(Set<String> panNumbers) {
Map<String, Id> result = new Map<String, Id>();
for (Account acc : [SELECT Id, PAN__c FROM Account WHERE PAN__c IN :panNumbers]) {
result.put(acc.PAN__c, acc.Id);
}
return result;
}*/
    public static Map<String, Id> getContactDetailsofCase(Set<String> incomingPhones) {
        Map<String, Id> result = new Map<String, Id>();
        Set<String> normalizedSet = new Set<String>();
        
        for (String phone : incomingPhones) {
            if (String.isNotBlank(phone)) {
                phone = normalizePhone(phone);
                if (phone.length() == 10) {
                    normalizedSet.add(phone);
                }
            }
        }
        
        if (normalizedSet.isEmpty()) {
            return result;
        }
        
        // Build dynamic LIKE conditions
        List<String> conditions = new List<String>();
        for (String phone : normalizedSet) {
            conditions.add('MobilePhone LIKE \'%' + phone + '\'');
        }
        
        String query = 'SELECT Id, Name, MobilePhone FROM Contact WHERE ' + String.join(conditions, ' OR ');
        //return Database.query(query);
        for (Contact con : Database.query(query)) {
            result.put(con.MobilePhone  , con.Id);
        }
        system.debug(result);
        return result;
    }
    /* public static String normalizePhone(String phone) {
phone = phone.replaceAll('[^0-9]', '');
if (phone.startsWith('91') && phone.length() > 10) {
phone = phone.substring(2);
}
return phone;
}
*/    
    public static String normalizePhone(String phone) {
        if (String.isBlank(phone)) return '';
        
        // Step 1: Remove spaces and hyphens ONLY
        phone = phone.replaceAll('[\\s\\-]', '');
        // Step 2: Remove '+'
        phone = phone.replaceAll('\\+', '');
        // Step 3: Remove all non-digit characters
        phone = phone.replaceAll('[^0-9]', '');       
        // Step 4: Remove '91' prefix if present and number is longer than 10 digits
        if (phone.startsWith('91') && phone.length() > 10) {
            phone = phone.substring(2);
        }   
        // Step 5: Remove starting '0' if present
        if (phone.startsWith('0')) {
            phone = phone.substring(1);
        }
        return phone;
    }
    // Method to load all configurations at once
    public static void loadConfigSettings() {
        // Query all config settings records from CMDT
        List<Call_Center_Configuration__mdt> configRecords = [SELECT Category__c, Key__c, Value_String__c, Value_Integer__c FROM Call_Center_Configuration__mdt];
        
        // Populate allowedSubjects
        for (Call_Center_Configuration__mdt record : configRecords) {
            if (record.Category__c == 'AllowedSubjects') {
                allowedSubjects.add(record.Value_String__c);
            } else if (record.Category__c == 'ValidLanguages') {
                validLanguages.add(record.Value_String__c);
            } else if (record.Category__c == 'CallerType') {
                callerTypeMap.put(record.Key__c, record.Value_String__c);
            } else if (record.Category__c == 'CSATScore') {
                if (record.Value_String__c == 'NOFEEDBACK') {
                    csatToScoreMap.put(record.Value_String__c, null);
                } else if (record.Value_Integer__c != null) {
                    csatToScoreMap.put(record.Value_String__c, Integer.valueOf(record.Value_Integer__c));
                }
            }
            
        }
    }
    
}