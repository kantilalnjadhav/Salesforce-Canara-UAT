public class CR_KfintechApiController {
    static boolean isEncrypted; 
    static{
        Configuration__mdt config = [SELECT Value__c FROM Configuration__mdt WHERE DeveloperName = 'Is_ApiEncryptionEnabled' ];
        isEncrypted = (config.Value__c == 'true');
    }
    @AuraEnabled
    public static Map<String,Object> InvestorSearchAPI(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.InvestorSearchAPI');
        system.debug('requestdata'+ reqData);  
        String endpoint = Configuration__mdt.getInstance('InvestorSearch_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        system.debug('httpResponse'+httpResponse.getBody());
        Map<String, Object> responseData = new Map<String, Object>();
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            system.debug('in condition');
            string responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }else{
                responseBodyData =  responseBody; 
            }
            System.debug('Response Body: ' + responseBody);
            Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            responseData.put('status', jsonResponse.get('status'));
            responseData.put('response', jsonResponse.get('response'));
            responseData.put('SchemeDetails', jsonResponse.get('SchemeDetails'));
            system.debug('responseData'+responseData);
            
        } else {
            system.debug('Failed to fetch Data');
        }
        //logData.put('status',(string)responseData.get('status'));
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return responseData;
    }
    Public static HttpResponse ApiCallout(String endpoint,String serviceMethod,String reqData){
        string dataToSend;
        if(isEncrypted){
            dataToSend = CR_Utility.EncodingUtility(reqData);
        }else{
            dataToSend = reqData;  
        }
        system.debug('dataToSend'+dataToSend);
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        HttpResponse response = new  HttpResponse();
        try{
            request.setTimeout(120000);
            request.setEndpoint('callout:KFIntech' + endpoint);
            request.setMethod(serviceMethod);
            request.setHeader('Content-Type','application/json');
            String orgUrl = System.Url.getOrgDomainUrl().toExternalForm();
            system.debug('orgUrl'+orgUrl);
            request.setHeader('Origin',orgUrl);
            request.setBody(dataToSend);
            system.debug('request'+request);
            response = http.send(request);  
            system.debug(' response in api '+response.getBody());
            
        }catch(Exception e) {
            CR_HandleCustomException.LogException(e, null);
            system.debug('exception occured'+e);
        }
        return response;
    }
    @AuraEnabled
    public static Map<String,Object> InvestorprofiledetailsAPI(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.InvestorprofiledetailsAPI');
        String endpoint = Configuration__mdt.getInstance('Investorprofiledetails_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        String responseBody = httpResponse.getBody();
        logData.put('response',responseBody);
        Map<String, Object> responseData = new Map<String, Object>();
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            system.debug('in condition');
            string responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }else{
                responseBodyData =  responseBody; 
            }
            System.debug('Response Body: ' + responseBodyData);
            Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            responseData.put('status', jsonResponse.get('status'));
            responseData.put('InvestorDetails', jsonResponse.get('InvestorDetails'));
            responseData.put('InvestorProfile', jsonResponse.get('InvestorProfile'));
            system.debug('responseData'+responseData);
            
        } else {
            system.debug('Failed to fetch Data');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return responseData;
    }
    @AuraEnabled
    public static Map<string,object> SIPDetailsAPI(Map<String,object> reqData){
        system.debug('called SIPDetailsAPI');
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.SIPDetailsAPI');
        Map<String, Object> responseData = new Map<String, Object>();
        Map<String, Object> jsonResponse = new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('SIPDetails_Endpoints').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            string responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }else{
                responseBodyData =  responseBody; 
            }
            System.debug('Response Body: ' + responseBody);
            jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            responseData.put('selectedFolio', jsonResponse.get('selectedFolio'));
            responseData.put('Scheme', jsonResponse.get('Scheme'));
            responseData.put('Plan', jsonResponse.get('Plan'));
            system.debug('before returning '+jsonResponse);
        }
        else{
            system.debug('failed to fetch');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return jsonResponse;
        
    }
    @AuraEnabled
    public static Map<string,object> SIPRegistrationTrackerAPI(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.SIPRegistrationTrackerAPI');
        Map<String, Object> responseData = new Map<String, Object>();
        Map<String, Object> jsonResponse = new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('SIPRegistrationTracker_Endpoints').Value__c;
        system.debug('endpoint '+endpoint);
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            string responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }else{
                responseBodyData =  responseBody; 
            }
            System.debug('Response Body: ' + responseBody);
            jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            responseData.put('selectedFolio', jsonResponse.get('selectedFolio'));
            responseData.put('Scheme', jsonResponse.get('Scheme'));
            responseData.put('Plan', jsonResponse.get('Plan'));
            system.debug('before returning '+jsonResponse);
        }
        else{
            system.debug('failed to fetch');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return jsonResponse;
        
    }
    
    @AuraEnabled
    public static Map<String, Object> InvestorBankDetailsAPI(Map<String, Object> reqData) {
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.InvestorBankDetailsAPI');
        String endpoint = Configuration__mdt.getInstance('Investorbankdetails_EndPoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
        Map<String, Object> responseData = new Map<String, Object>();
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            system.debug('in condition');
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            
            if (isEncrypted) {
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            } else {
                responseBodyData = responseBody;
            }
            
            system.debug('Response Body: ' + responseBody);
            Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            
            responseData.put('status', jsonResponse.get('status'));
            responseData.put('response', jsonResponse.get('response'));
            system.debug('responseData' + responseData);
        } else {
            system.debug('Failed to fetch Data');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return responseData;
    }
    @AuraEnabled
    public static  Map<String, Object> TransActDetailsAPI(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.TransActDetailsAPI');
        Map<String, Object> responsedetails =new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('TransActDetails_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }
            else{
                responseBodyData =  responseBody; 
            }
            System.debug('Response Body: ' + responseBodyData);
            responsedetails=(Map<String, Object>)JSON.deserializeUntyped(responseBodyData);
            System.debug('Response Body: ' + responsedetails);
        }
        else {
            system.debug('Failed to fetch Data');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return responsedetails;
    }
    @AuraEnabled
    public static  Map<String, Object> DownloadAccountStatement(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.DownloadAccountStatement');
        Map<String, Object> response =new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('DownloadAcctSt_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }
            else{
                responseBodyData =  responseBody; 
            }
            System.debug('Response Body: ' + responseBodyData);
            response=(Map<String, Object>)JSON.deserializeUntyped(responseBodyData);
            System.debug('Response Body: ' + response);
        }
        else {
            system.debug('Failed to fetch Data');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return response;
    }
    
    @AuraEnabled
    public static  Map<String, Object> GetCapitalGainorLossStatement(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.GetCapitalGainorLossStatement');
        Map<String, Object> response =new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('GetCapitGainorLossSt_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }
            else{
                responseBodyData =  responseBody; 
                
            }
            System.debug('Response Body: ' + responseBodyData);
            response=(Map<String, Object>)JSON.deserializeUntyped(responseBodyData);
            System.debug('Response Body: ' + response);
        }
        else {
            system.debug('Failed to fetch Data'+ CR_Utility.DecodingUtility(httpResponse.getBody()));
            system.debug('responseStatus'+httpResponse.getStatus());
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        
        return response;
    } 
    
    
    @AuraEnabled
    public static Map<String, Object> getDistributorDetailsAPI(Map<String, Object> reqData) {
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.getDistributorDetailsAPI');
        Map<String, Object> responseData = new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('DistributorDetails_EndPoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            
            if (isEncrypted) {
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            } else {
                responseBodyData = responseBody;
            }
            
            Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            responseData.put('status', jsonResponse.get('status'));
            responseData.put('DistributorDetails', jsonResponse.get('DistributorDetails'));
            responseData.put('BankDetails', jsonResponse.get('BankDetails'));
            responseData.put('SelfDeclarationDetails', jsonResponse.get('SelfDeclarationDetails'));
        } else {
            System.debug('Failed to fetch Distributor Details');
        }
        system.debug('before returning '+responseData);
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return responseData;
    }
    @AuraEnabled
    public static map<string,object> GetMultipleBankRegDetails(Map<String, Object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.GetMultipleBankRegDetails');
        Map<String, Object> responseData = new Map<String, Object>();
        Map<String, Object> jsonResponse = new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('MultipleBankRegistrationdetails_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            
            if (isEncrypted) {
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            } else {
                responseBodyData = responseBody;
            }
            
            jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            
            system.debug('before returning '+jsonResponse);
        }
        else{
            system.debug('failed to fetch');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return jsonResponse;
    }
    
    @AuraEnabled
    public static map<string,object> GetCorporateDocuments(Map<String, Object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.GetCorporateDocuments');
        Map<String, Object> responseData = new Map<String, Object>();
        Map<String, Object> jsonResponse = new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('Corporate_Documents_EndPoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            
            if (isEncrypted) {
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            } else {
                responseBodyData = responseBody;
            }
            
            jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
            
            system.debug('before returning '+jsonResponse);
        }
        else{
            system.debug('failed to fetch');
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        return jsonResponse;
    }
 /*   @AuraEnabled
    public static  Map<String, Object> fetchNCTQueryDetails(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.fetchNCTQueryDetails');
        Map<String, Object> response =new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('FetchNCTQueryDetails_Endpoint').Value__c;
        system.debug('endpoint'+endpoint);
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        system.debug('httpResponsestatus'+httpResponse.getStatusCode());
        system.debug('httpResponse'+ CR_Utility.DecodingUtility( httpResponse.getBody()));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }
            else{
                responseBodyData =  responseBody; 
                
            }
            System.debug('Response Body: ' + responseBodyData);
            response=(Map<String, Object>)JSON.deserializeUntyped(responseBodyData);
            System.debug('Response Body: ' + response);
        }
        else {
            system.debug('Failed to fetch Data'+ CR_Utility.DecodingUtility(httpResponse.getBody()));
            system.debug('responseStatus'+httpResponse.getStatus());
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        system.debug('response'+response);
        return response;
    } 
*/
   @future(callout = true)
    public static Void SendCaseDetailsToKBOLT(string recId) {
        case caseData = [ SELECT Id,CR_Folio_Number__c,CR_Reference_Number__c,CR_Description__c,contact.Name,Origin,CR_Type_of_Callers__c FROM CASE WHERE Id =: recId LIMIT 1];
        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('FolioNumber', caseData.CR_Folio_Number__c);
        if(caseData.CR_Description__c!= Null){
        requestBody.put('Remarks', caseData.CR_Description__c);
        }else{
         requestBody.put('Remarks', 'NA');   
        }
        if(caseData.contact!= Null){
        requestBody.put('Name', caseData.contact.Name);
        }else{
        requestBody.put('Name','Unknown');   
        }
        requestBody.put('Mode', caseData.Origin);
        requestBody.put('Source', caseData.CR_Type_of_Callers__c);
        system.debug('requestBody'+requestBody);
        Map<String, Object> response =new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('CaseDetailsToKBOLT_Endpoint').Value__c; 
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(requestBody));

        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            system.debug('responseBody'+responseBody);
            String responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
                system.debug('responseBodyData'+responseBodyData);
            }
            else{
                responseBodyData =  responseBody; 
                
            }
            System.debug('Response Body: ' + responseBodyData);
            response=(Map<String, Object>)JSON.deserializeUntyped(responseBodyData);
            System.debug('Response Body: ' + response);
            List<Object> responseList = (List<Object>) response.get('response');
            if (responseList != null && !responseList.isEmpty()) {
                Map<String, Object> responseData = (Map<String, Object>) responseList[0];
                object rNo = responseData.get('Refno');
                if(rNo!= Null){
                    string refNo = string.valueof(rNo);
                    System.debug('CR_Reference_Number__c: ' + refNo);
                    caseData.CR_Reference_Number__c = refNo;
                    update caseData;
                }
            }
        }
        else {
            system.debug('Failed to fetch Data'+ CR_Utility.DecodingUtility(httpResponse.getBody()));
            system.debug('responseStatus'+httpResponse.getStatus());
        }
    }
    
  /*  
***agent_id***
* This will be users extension number
***status_code***
* 1 => IDLE (Update code)
* 2 => BREAK (Update code)
* 3 => TALK (Update code)
* 4 => RESERVE (Update code)
* 5 => WRAPUP (Update code)
* 0 => LOGOFF (Update code)
* 6 => Attach Service
* 7 => Detach Service
* 8 => Read Service
* 9 => Read Extesnion Status
* 10=> Returns, service based extensions details
* 11=> Returns, All extensions detail with services name and id
* 12=> Trunk view detail	
***service_id***
* 26 => CRMF
* 89 => CRMF VRM Outbound
* 91 => CRMF VRM Inbound
* 93 => CRMF DIST - EAST
* 94 => CRMF DIST - WEST
* 95 => CRMF DIST - NORTH
* 96 => CRMF DIST - SOUTH
* 97 => CRMF DIST
* 99 => CRMF SALES FORCE
* 100 => CRMF Investor OUTBOUND
* 101 => CRMF Distributor Outbound
*/
    @AuraEnabled
    public static Map<String, Object> agentExtensionStatusAPI(String statusCode, String agentId, String serviceId) {
        Map<String, Object> responseData = new Map<String, Object>();
        Map<String, Object> reqData = new Map<String, Object>{
            'status_code' => statusCode,
                'agent_id'    => agentId,
                'service_id'  => serviceId
                };
                    
                    Map<String, Object> logData = new Map<String, Object>{
                        'request'        => JSON.serialize(reqData),
                            'recordtypeName' => 'API Logs',
                            'method'         => 'CR_KfintechApiController.agentExtensionStatusAPI'
                            };
                                
                                System.debug('Request Data: ' + reqData);
        
        String endpoint = Configuration__mdt.getInstance('ExtensionStatus_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
        String responseBody = httpResponse != null ? httpResponse.getBody() : null;
        
        logData.put('response', responseBody);
        System.debug('HTTP Response: ' + responseBody);
        
        if (httpResponse != null && httpResponse.getStatusCode() == 200 && String.isNotBlank(responseBody)) {
            String responseBodyData = isEncrypted ? CR_Utility.DecodingUtility(responseBody) : responseBody;
            logData.put('response', responseBodyData);
            System.debug('Parsed Response Body: ' + responseBodyData);
            
            try {
                Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
                responseData.put('status', jsonResponse.get('status'));
                responseData.put('response', jsonResponse.get('response'));
            } catch (Exception e) {
                CR_HandleCustomException.LogException(e, null);
                System.debug('Error parsing JSON: ' + e.getMessage());
                responseData.put('status', 'error');
                responseData.put('response', 'Invalid JSON response');
            }
        } else {
            System.debug('Failed to fetch valid data');
            responseData.put('status', 'error');
            responseData.put('response', 'HTTP request failed or returned invalid data');
        }
        try {
            string serializeddata = JSON.serialize(logData);
            Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(serializeddata);
            CR_Utility.createApiLogs(dataMap);
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
        return responseData;
    }
    
    @AuraEnabled
    public static Map<String, Object> agentExtensionStatusAPII(String statusCode, String agentId, String serviceId) {
        try {
            if (String.isBlank(statusCode) || String.isBlank(agentId) || String.isBlank(serviceId)) {
                throw new AuraHandledException('Status code, Agent ID, and Service ID are required');
            }
            
            String responseBody;
            Map<String, String> reqData = new Map<String, String>{
                'status_code' => statusCode,
                    'agent_id' => agentId,
                    'service_id' => serviceId
                    };
                        
                        Map<String, Object> logData = new Map<String, Object>{
                            'request' => JSON.serialize(reqData),
                                'recordtypeName' => 'API Logs',
                                'method' => 'CR_KfintechApiController.agentExtensionStatusAPI'
                                };
                                    
                                    String endpoint = Configuration__mdt.getInstance('ExtensionStatus_Endpoint').Value__c;
            Map<String, Object> responseData = new Map<String, Object>();
            
            
            Set<String> updateCodes = new Set<String>{'0','1','2','3','4','5'};
                
                if (updateCodes.contains(statusCode)) {
                    System.debug('Updating status with code: ' + statusCode);
                    
                    // First call to update the status
                    HttpResponse updateResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
                    logData.put('updateResponse', updateResponse.getBody());
                    
                    System.debug('Status update response: ' + updateResponse.getBody());
                    
                    // Second call to read the status using code 9
                    Map<String, String> readReqData = new Map<String, String>{
                        'status_code' => '9',  
                            'agent_id' => agentId,
                            'service_id' => serviceId
                            };
                                
                                HttpResponse readResponse = ApiCallout(endpoint, 'POST', JSON.serialize(readReqData));
                    responseBody = readResponse.getBody();
                    logData.put('readResponse', responseBody);
                    
                } else {
                    
                    HttpResponse httpResponse = ApiCallout(endpoint, 'POST', JSON.serialize(reqData));
                    responseBody = httpResponse.getBody();
                    logData.put('response', responseBody);
                }
            
            System.debug('Final Response Body: ' + responseBody);
            
            if (String.isNotBlank(responseBody)) {
                String responseBodyData = isEncrypted ? CR_Utility.DecodingUtility(responseBody) : responseBody;
                
                try {
                    Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBodyData);
                    Map<String, Object> status = (Map<String, Object>)jsonResponse.get('status');
                    Map<String, Object> response = (Map<String, Object>)jsonResponse.get('response');
                    
                    responseData.put('statusCode', status.get('statuscode'));
                    responseData.put('message', status.get('message'));
                    responseData.put('response', response);
                    
                } catch (Exception e) {
                    System.debug('Error parsing JSON: ' + e.getMessage());
                    responseData.put('status', 'error');
                    responseData.put('message', 'Invalid JSON response: ' + e.getMessage());
                }
            } else {
                responseData.put('status', 'error');
                responseData.put('message', 'No response received from server');
            }
            
            try {
                string serializeddata = JSON.serialize(logData);
                Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(serializeddata);
                CR_Utility.createApiLogs(dataMap);
            } catch (Exception e) {
                System.debug('Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
                
            }
            return responseData;
            
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('Error: ' + e.getMessage());
        }
    }
    
      @AuraEnabled
    public static  Map<String, Object> GetDownloadARNBasedAccountStat(Map<String,object> reqData){
        map<string,object> logData = new map<string,object>();
        LogData.put('request',Json.serialize(reqData));
        LogData.put('recordtypeName','API Logs');
        LogData.put('method','CR_KfintechApiController.GetDownloadARNBasedAccountStat');
        Map<String, Object> response =new Map<String, Object>();
        String endpoint = Configuration__mdt.getInstance('GetDownloadARNBasedAccountStat_Endpoint').Value__c;
        HttpResponse httpResponse = ApiCallout(endpoint,'POST',JSON.serialize(reqData));
        logData.put('response',httpResponse.getBody());
        if (httpResponse != null && httpResponse.getStatusCode() == 200) {
            String responseBody = httpResponse.getBody();
            String responseBodyData;
            if(isEncrypted){
                responseBodyData = CR_Utility.DecodingUtility(responseBody);
            }
            else{
                responseBodyData =  responseBody; 
                
            }
            System.debug('Response Body: ' + responseBodyData);
            response=(Map<String, Object>)JSON.deserializeUntyped(responseBodyData);
            System.debug('Response Body: ' + response);
        }
        else {
            system.debug('Failed to fetch Data'+ CR_Utility.DecodingUtility(httpResponse.getBody()));
            system.debug('responseStatus'+httpResponse.getStatus());
        }
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        
        return response;
    } 
   
}