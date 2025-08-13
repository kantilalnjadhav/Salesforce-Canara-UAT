global class CR_Utility {
    @AuraEnabled
    global static string EncodingUtility(string value){
        system.debug('base64Encode=value=>' + value);
        string keyVal;
        string dataEncoded;
        string settingsname = 'CR_Crypto_Key';
        string encryptionMeta = 'CR_EncryptionType';
        string ivSettingsName = 'CR_EncryptionIV';
        string encryptionType ; 
        string ivValue;
        try{
            Blob data = Blob.valueOf(value);
            Configuration__mdt setting = Configuration__mdt.getInstance(settingsname);
            Configuration__mdt encryption = Configuration__mdt.getInstance(encryptionMeta);
            Configuration__mdt ivDetails = Configuration__mdt.getInstance(ivSettingsName);
            if (setting.Value__c != null) {
                keyVal  = setting.Value__c;
                encryptionType = encryption.Value__c;
                ivValue = ivDetails.Value__c;
                system.debug('base64key'+keyVal);
                
                Blob keyBlob = Blob.valueOf(keyVal);
                String base64KeyEncode = EncodingUtil.base64Encode(keyBlob);
                
                System.Debug('Encryption Key -------'+base64KeyEncode);            
                
                blob ivkeyblob = Blob.ValueOf(ivValue);
                String base64Iv = EncodingUtil.base64Encode(ivkeyblob);
                System.Debug('IV================'+base64Iv);
                Blob decodedKey = EncodingUtil.base64Decode(base64KeyEncode);
                Blob decodedIv = EncodingUtil.base64Decode(base64Iv);
                Blob encryptedData = Crypto.encrypt(encryptionType,decodedKey,decodedIv, data);
                dataEncoded =  EncodingUtil.base64Encode(encryptedData);
                
                system.debug('dataEncoded' +dataEncoded);
            }
            System.debug('dataEncoded: '+dataEncoded);
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            
        }
        return dataEncoded;
    }
    @AuraEnabled
    global static string DecodingUtility(string encodedData){
        system.debug('base64Decode=value=>' + encodedData);
        string keyVal;
        Blob decryptedData;
        string encryptionMeta = 'CR_EncryptionType';
        string encryptionType ;
        string ivSettingsName = 'CR_EncryptionIV';
        string settingsname = 'CR_Crypto_Key';
        string ivValue;
        try{
            Configuration__mdt setting = Configuration__mdt.getInstance(settingsname);
            Configuration__mdt encryption = Configuration__mdt.getInstance(encryptionMeta);
            Configuration__mdt ivDetails = Configuration__mdt.getInstance(ivSettingsName);
            if (setting.Value__c != null) {
                System.Debug('encryption.Value__c..............'+encryption.Value__c);
                System.Debug('setting.Value__c..................'+setting.Value__c);
                System.Debug('ivDetails.Value__c................'+ivDetails.Value__c);
                keyVal  = setting.Value__c;
                encryptionType = encryption.Value__c;
                ivValue = ivDetails.Value__c;
                Blob keyBlob = Blob.valueOf(keyVal);
                
                Blob decodedKey = keyBlob;
                Blob ivBlob = Blob.valueOf(ivValue);
                Blob decodedIv = ivBlob;
                Blob data = EncodingUtil.base64Decode(encodedData.trim());
                
                decryptedData = Crypto.decrypt(encryptionType, decodedKey, decodedIv, data);
                system.debug('decryptedData'+decryptedData);
                system.debug('decryptedData.toString()'+ decryptedData.toString());
            }
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            
            
        }
        return decryptedData.toString();
        
    }
    @future
    global static void createApiLogsAsync(String logDataJson) {
        Map<String, Object> logData = (Map<String, Object>) JSON.deserializeUntyped(logDataJson);
        createApiLogs(logData);
    }
    public static void createApiLogs(Map<string,object>logData){
        Integer maxFieldLength = 130000;
        String sObjName;
        string recordtypeName = (string)logData.get('recordtypeName');
        if(recordtypeName == null){
            recordtypeName = 'API Logs';
        }
        
        system.debug('recordtypeName'+recordtypeName);
        string request = (string)logData.get('request');
        string response =(string)logData.get('response');
        string status = (string)logData.get('status');
        string method = (string)logData.get('method');
        system.debug('method'+method);
        //Id recId = Schema.SObjectType.CR_System_Log__c.getRecordTypeInfosByName().get(recordtypeName).getRecordTypeId();
        Id recId = CR_System_Log__c.sObjectType.getDescribe().getRecordTypeInfosByName().get(recordtypeName).getRecordTypeId();
        system.debug('recid'+recId);
        if (request != null && request.length() > maxFieldLength) {
            request = request.substring(0, maxFieldLength);
        }
        if (response != null && response.length() > maxFieldLength) {
            response = response.substring(0, maxFieldLength);
        }
        CR_System_Log__c logInfo = new CR_System_Log__c();
        logInfo.Request__c = request;
        logInfo.Response__c = response;
        logInfo.RecordTypeId = recId;
        if (String.isNotBlank(method)) {
            List<String> parts = method.split('\\.');
            
            if (parts.size() == 2) {
                logInfo.ClassName__c = parts[0];
                logInfo.MethodName__c = parts[1];
            } else if (parts.size() == 1) {
                logInfo.ClassName__c = parts[0];
                logInfo.MethodName__c ='Unknown';
            } else {
                logInfo.ClassName__c = 'Unknown';
                logInfo.MethodName__c ='Unknown';
            }
        }
        
        //logInfo.Object_Name__c = status; 
        Insert logInfo;
    }
    public static Date getBlockDate() {
        Date firstDay = Date.newInstance(Date.today().year(), Date.today().month(), 1);
        Date fifthDay = firstDay;
        Integer weekdaysCount = 0;
        while (weekdaysCount < 5) {
            if (!isWeekend(fifthDay)) {
                weekdaysCount++;
            }
            if (weekdaysCount < 5) { 
                fifthDay = fifthDay.addDays(1);
            }
        }
        return fifthDay;
    }
    public static boolean isWeekend(Date dateVal){
        Datetime tempDateTime = ( DateTime )dateVal;
        String dayOfWeek = tempDateTime.formatGMT( 'EEEE' );
        if(dayOfWeek == 'saturday' || dayOfWeek == 'sunday'){
            return true;
        }
        
        return false;
    }
    
    public static void SendNotificationTOSFUsers(Set<String> recipientsIds,string title,Map<string,string> message,string targetId){
        CustomNotificationType notificationType = [SELECT Id, DeveloperName FROM CustomNotificationType  WHERE DeveloperName='UserNotification'];
        for (String recipientId : recipientsIds) {
            if (message.containsKey(recipientId)) {
                
                Messaging.CustomNotification notification = new Messaging.CustomNotification();
                notification.setTitle(title);
                notification.setBody((string)message.get(recipientId));
                notification.setNotificationTypeId(notificationType.Id);
                notification.setTargetId(targetId);
                try {
                    notification.send(new set<string>{recipientId});
                }
                catch (Exception e) {
                    CR_HandleCustomException.LogException(e,targetId );
                    System.debug('Problem sending notification: ' + e.getMessage());
                }
            }
        }
    }
}