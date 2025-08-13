@IsTest
public class CR_ExposeIVRAPI_Test {
     @testSetup
    static void setupTestData() {
        // Create a test Account
        Account testAccount = new Account(Name = 'Test Account', PAN__c = 'ABCDE1234F');
        insert testAccount;
        
             CR_Call_Log__c testCallLog = new CR_Call_Log__c(
            CallEndTime__c = DateTime.now(),
            CLI__c = '9999999999',
            CallStartTime__c = DateTime.now().addMinutes(-5),
            FromPhoneNumber__c = '8888888888',
            Call_Number__c = '1234567890',
            DNI__c = '9876543210'
        );
        insert testCallLog;


    }
     @isTest
    static void testSaveIvrData_Success() {
        // Create a mock request
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/insertIvrDataToSf/';
        req.httpMethod = 'POST';
         
        //String requestBody = '[{"category":"Test","status":"Open","phone":"9999999999","cli":"9999999999","dni":"9876543210","callstarttime":"2024-02-01T10:00:00.000Z","callDisconnectTime":"2024-02-01T10:05:00.000Z","description":"Test Description","subject":"Test Subject","name":"Test Name","folioNumber":"FOLIO123","panNumber":"TESTPAN123","call_number":"1234567890","typeofCaller":"Individual"}]';
        String requestBody = '[{"category":"Test Category","status":"Open","phone":"9999999999",'
            + '"cli":"9999999999","dni":"9876543210","callstarttime":"2025-02-17 12:51:25",'
            + '"callWaitTime":"2025-02-17 12:52:25","callRingTime":"2025-02-17 12:52:35","callAnsweredTime":"2025-02-17 12:52:40","callDisconnectTime":"2025-02-17 12:55:25",'
            + '"description":"RECIEVED;ENGLISH;INVESTOR;AGENT;XFR_ENGLISH;AGENT;Feedback","subject":"Good","csat":"Good","name":"Test",'
            + '"folioNumber":"FOLIO123","panNumber":"ABCDE1234F","call_number":"1234567890","recId":"",'
            + '"typeofCaller":"investor"}]';
        req.requestBody = Blob.valueOf(CR_Utility.EncodingUtility(requestBody));
        RestContext.request = req;
        RestContext.response = res;
        
        // Call the method
        Test.startTest();
        String response = CR_ExposeIVRApi.saveIvrData();
        Test.stopTest();

       
        // Verify case was created
       // List<Case> insertedCases = [SELECT Id, Origin, Status, Description FROM Case WHERE status = 'Closed'];
        //System.assertEquals('IVR', insertedCases[0].Origin, 'Case origin should be IVR');
        //System.assertEquals('Closed', insertedCases[0].Status, 'Case status should be Closed');
    }

    @isTest
    static void testSaveIvrData_Success1() {
        // Create a mock request
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/insertIvrDataToSf/';
        req.httpMethod = 'POST';
         
        //String requestBody = '[{"category":"Test","status":"Open","phone":"9999999999","cli":"9999999999","dni":"9876543210","callstarttime":"2024-02-01T10:00:00.000Z","callDisconnectTime":"2024-02-01T10:05:00.000Z","description":"Test Description","subject":"Test Subject","name":"Test Name","folioNumber":"FOLIO123","panNumber":"TESTPAN123","call_number":"1234567890","typeofCaller":"Individual"}]';
        String requestBody = '[{"category":"Test Category","status":"Open","phone":"9999999999",'
            + '"cli":"9999999999","dni":"9876543210","callstarttime":"2025-02-17 12:51:25",'
            + '"callWaitTime":"2025-02-17 12:52:25","callRingTime":"2025-02-17 12:52:35","callAnsweredTime":"2025-02-17 12:52:40","callDisconnectTime":"2025-02-17 12:55:25",'
            + '"description":"RECIEVED;ENGLISH;INVESTOR;AGENT;XFR_ENGLISH;AGENT;Feedback;END","subject":"END","csat":"Good","name":"Test",'
            + '"folioNumber":"FOLIO123","panNumber":"ABCDE1234F","call_number":"1234567890","recId":"",'
            + '"typeofCaller":"investor"}]';
        req.requestBody = Blob.valueOf(CR_Utility.EncodingUtility(requestBody));
        RestContext.request = req;
        RestContext.response = res;
        
        // Call the method
        Test.startTest();
        String response = CR_ExposeIVRApi.saveIvrData();
        Test.stopTest();

       
        // Verify case was created
       // List<Case> insertedCases = [SELECT Id, Origin, Status, Description FROM Case WHERE status = 'Closed'];
        //System.assertEquals('IVR', insertedCases[0].Origin, 'Case origin should be IVR');
        //System.assertEquals('Closed', insertedCases[0].Status, 'Case status should be Closed');
    }
     @isTest
    static void testSaveIvrData_Failed() {
        // Create a mock request
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/insertIvrDataToSf/';
        req.httpMethod = 'POST';
         
        //String requestBody = '[{"category":"Test","status":"Open","phone":"9999999999","cli":"9999999999","dni":"9876543210","callstarttime":"2024-02-01T10:00:00.000Z","callDisconnectTime":"2024-02-01T10:05:00.000Z","description":"Test Description","subject":"Test Subject","name":"Test Name","folioNumber":"FOLIO123","panNumber":"TESTPAN123","call_number":"1234567890","typeofCaller":"Individual"}]';
        String requestBody = '[{"category":"Test Category","status":"Open","phone":"9999999999",'
            + '"cli":"9999999999","dni":"9876543210","callstarttime":"2025-02-17 12:51:25",'
            + '"callWaitTime":"1900-01-01 00:00:00","callRingTime":"1900-01-01 00:00:00","callDisconnectTime":"2025-02-17 12:51:25",'
            + '"description":"RECIEVED;ENGLISH;INVESTOR;AGENT;XFR_ENGLISH;AGENT;Feedback","subject":"Good","name":"Test",'
            + '"folioNumber":"FOLIO123","panNumber":"ABCDE1234F","call_number":"1234567890",'
            + '"typeofCaller":"Test"}]';
        req.requestBody = Blob.valueOf(CR_Utility.EncodingUtility(requestBody));
        RestContext.request = req;
        RestContext.response = res;
        
        // Call the method
        Test.startTest();
        String response = CR_ExposeIVRApi.saveIvrData();
    
        Test.stopTest();

       
    }


}