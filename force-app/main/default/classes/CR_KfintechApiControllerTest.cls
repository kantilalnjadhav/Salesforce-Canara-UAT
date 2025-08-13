@isTest
private class CR_KfintechApiControllerTest {
    static string response = '{"status":[{"statuscode":200,"message":"Success"}],"response":[{"Fund":"101","Acno":1078574332,"BankName":"COSMOS CO","BankAcno":"0320501082086","IFSC":"COSB0000032","DefaultBank":"N","City":"PUNE","PennyDrop":null},{"Fund":"101","Acno":1078574332,"BankName":"HDFC BANK","BankAcno":"01491460009664","IFSC":"HDFC0000149","DefaultBank":"Y","City":"PUNE","PennyDrop":null}]}';
    // static String encodedResponse = '7k9qONp4HkULZN1Ih+0bi/bDcYKIyC7pE/ucZJNty6ZLaNtdT2pp7pP9ssPY3K5aU4yl4AygBun5QCXI0uXo0HC2ttA+DxHE8yj0ItdQh4DevcQEhgkkQLWkDgIO8HsHi8ls9KvV43vvfyx5cxHYYmboFfECapBb1dG8g2WnyaEhC1eL7McthqsNVeDOMxLhH0v21YZU5qcR0+p+mDWY92WubAbnldGr0ZV7Ghaju1Y1rnOBod1acKo1V2Oua5Pkar3p9n4Xg4sbDR9JIabtaQ==';
    @TestSetup
    static void setupTestData() {
        // Create test Configuration__mdt records
        Configuration__mdt encryptionConfig = new Configuration__mdt(
            DeveloperName = 'Is_ApiEncryptionEnabled',
            Value__c = 'true'
        );
        
        Configuration__mdt searchEndpoint = new Configuration__mdt(
            DeveloperName = 'InvestorSearch_Endpoint',
            Value__c = '/test/search'
        );
        
        Configuration__mdt transactEndpoint = new Configuration__mdt(
            DeveloperName = 'TransActDetails_Endpoint', 
            Value__c = '/test/transact'
        );
        Configuration__mdt ARNbasedAccountstat = new Configuration__mdt(
            DeveloperName = 'GetDownloadARNBasedAccountStat_Endpoint', 
            Value__c = '/test/ARNbasedAccountstat'
        );
    }
    
    @isTest
    static void testInvestorprofiledetailsAPI_Success() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        // '{"status":,"InvestorDetails":{"name":"test"},"InvestorProfile":{"profile":"data"}}'));
        
        Test.startTest();
        CR_KfintechApiController.InvestorprofiledetailsAPI(requestData);
        Test.stopTest();
        
        //System.assertEquals('SUCCESS', response.get('status'));
        // System.assertNotEquals(null, response.get('InvestorDetails'));
        //System.assertNotEquals(null, response.get('InvestorProfile'));
    }
    
    @isTest
    static void testInvestorprofiledetailsAPI_Error() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.InvestorprofiledetailsAPI(requestData);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testInvestorSearchAPI_Success() {
        // Setup test data
        Map<String,Object> requestData = new Map<String,Object>{
            'testKey' => 'testValue'
                };
                    
                    // Setup mock response
                    string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        //  '{"status":"SUCCESS","response":{"data":"test"},"SchemeDetails":{"scheme":"test"}}'));
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.InvestorSearchAPI(requestData);
        Test.stopTest();
        
        // Verify response
        
    }
    
    @isTest 
    static void testInvestorSearchAPI_Error() {
        Map<String,Object> requestData = new Map<String,Object>{
            'testKey' => 'testValue'
                };
                    string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.InvestorSearchAPI(requestData);
        Test.stopTest();
        
        // System.assertEquals(null, response.get('status'));
    }
    
    @isTest
    static void testTransActDetailsAPI_Success() {
        Map<String,Object> requestData = new Map<String,Object>{
            'testKey' => 'testValue'
                };
                    string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        //'{"status":"SUCCESS","details":"test data"}'));
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.TransActDetailsAPI(requestData);
        Test.stopTest();
        
        //System.assertEquals('SUCCESS', response.get('status'));
    }
    
    @isTest
    static void testTransActDetailsAPI_Error() {
        Map<String,Object> requestData = new Map<String,Object>{
            'testKey' => 'testValue'
                };
                    string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.TransActDetailsAPI(requestData);
        Test.stopTest();
        
        // System.assertEquals(null, response.get('status'));
    }
    
    @isTest
    static void testSIPDetailsAPI_Success() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        // '{"selectedFolio":"folio1","Scheme":"scheme1","Plan":"plan1"}'));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.SIPDetailsAPI(requestData);
        Test.stopTest();
        
        //  System.assertEquals('folio1', response.get('selectedFolio'));
        // System.assertEquals('scheme1', response.get('Scheme'));
        // System.assertEquals('plan1', response.get('Plan'));
    }
    
    @isTest
    static void testSIPDetailsAPI_Error() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.SIPDetailsAPI(requestData);
        Test.stopTest();
        
        // System.assertEquals(null, response.get('selectedFolio'));
    }
    
    @isTest
    static void testSIPRegistrationTrackerAPI_Success() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        //Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(200,'{"status": [{"statuscode": 200,"message": "Success" }],"response": [{"fund": "101" } ]}'));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.SIPRegistrationTrackerAPI(requestData);
        Test.stopTest();
        
        //System.assertEquals('folio1', response.get('selectedFolio'));
        //System.assertEquals('scheme1', response.get('Scheme'));
        // System.assertEquals('plan1', response.get('Plan'));
    }
    
    @isTest
    static void testSIPRegistrationTrackerAPI_Error() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        //Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(400, ''));
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.SIPRegistrationTrackerAPI(requestData);
        Test.stopTest();
        
        // System.assertEquals(null, response.get('selectedFolio'));
    }
    
    @isTest
    static void testInvestorBankDetailsAPI_Success() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        // Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(200,
        //  '{"status":"SUCCESS","response":"bank details"}'));
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.InvestorBankDetailsAPI(requestData);
        Test.stopTest();
        
        //System.assertEquals('SUCCESS', response.get('status'));
        //System.assertEquals('bank details', response.get('response'));
    }
    
    @isTest
    static void testGetDistributorDetailsAPI_Success() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.getDistributorDetailsAPI(requestData);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testGetDistributorDetailsAPI_Error() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.getDistributorDetailsAPI(requestData);
        Test.stopTest();
        
        
    }
    @isTest
    static void testGetCorporateDocuments_Success() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.GetCorporateDocuments(requestData);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testGetCorporateDocuments_Error() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse)); 
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.GetCorporateDocuments(requestData);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testGetMultipleBankRegDetails_Success() {
        // Prepare request data
        Map<String, Object> reqData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        // Set mock response for the HTTP callout
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.GetMultipleBankRegDetails(reqData);
        Test.stopTest();
        
        
        
    }
    @isTest
    static void testGetMultipleBankRegDetails_Error() {
        // Prepare request data
        Map<String, Object> reqData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        // Set mock response for the HTTP callout
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.GetMultipleBankRegDetails(reqData);
        Test.stopTest();
        
        
    }
    
    /*    
@isTest
static void testInvestorBankDetailsAPI_Success() {
// JSON response to be base64-encoded
String jsonResponse = '{"status":"SUCCESS","response":"bank details"}';

// Base64-encode the response body
String base64EncodedResponse = EncodingUtil.base64Encode(Blob.valueOf(jsonResponse));

// Mock the response
// Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(200, base64EncodedResponse));
Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
Test.startTest();
Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
Map<String, Object> response = CR_KfintechApiController.InvestorBankDetailsAPI(requestData);
Test.stopTest();

System.assertEquals('SUCCESS', response.get('status'));
System.assertEquals('bank details', response.get('response'));
}
*/
    
    @isTest
    static void testInvestorBankDetailsAPI_Error() {
        Map<String, Object> requestData = new Map<String, Object>{'key' => 'value'};
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        // Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(400, ''));
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.InvestorBankDetailsAPI(requestData);
        Test.stopTest();
        
        //System.assertEquals(null, response.get('status'));
    }
    
    @isTest
    static void DownloadAccountStatement_EmailSuccess() {
        Map<String,object> reqData= new Map<String,object>();
        reqData.put('FolioNumber','10422617134');
        reqData.put('FromDate','');
        reqData.put('ToDate','');
        reqData.put('EmailID','test@abc.com');
        reqData.put('StatementType','Email');
        reqData.put('Frequency','M');
        reqData.put('Scheme','');
        reqData.put('Plan','');
        reqData.put('Option','');
        string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.DownloadAccountStatement(reqData);
        Test.stopTest();
        
        
    }
    @isTest
    static void DownloadAccountStatement_DownloadSuccess() {
        Map<String,object> reqData= new Map<String,object>();
        reqData.put('FolioNumber','10422617134');
        reqData.put('FromDate','');
        reqData.put('ToDate','');
        reqData.put('EmailID','test@abc.com');
        reqData.put('StatementType','Download');
        reqData.put('Frequency','M');
        reqData.put('Scheme','');
        reqData.put('Plan','');
        reqData.put('Option','');
        string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.DownloadAccountStatement(reqData);
        Test.stopTest();
        
        
    }
    @isTest
    static void GetCapitalGainorLossStatement_EmailSuccess() {
        list<Map<String,object>> nlist= new list<Map<String,object>>();
        Map<String,object> scheme= new Map<String,object>();
        scheme.put('schemesSelected','EQ');
        scheme.put('PlanSelected','GP');
        scheme.put('OptionSelected','G');
        nlist.add(scheme);
        Map<String,object> reqData= new Map<String,object>();
        reqData.put('folioNumber','10422617134');
        reqData.put('StatementMode','Email');
        reqData.put('Frequency','M');
        reqData.put('fromDate','');
        reqData.put('toDate','');
        reqData.put('PeriodselectedType','');
        reqData.put('SchemeAndPlan',nlist);
        reqData.put('EmailID','test@abc.com');
        string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.GetCapitalGainorLossStatement(reqData);
        Test.stopTest();
        
        
    }
    @isTest
    static void GetCapitalGainorLossStatement_DownloadSuccess() {
        list<Map<String,object>> nlist= new list<Map<String,object>>();
        Map<String,object> scheme= new Map<String,object>();
        scheme.put('schemesSelected','EQ');
        scheme.put('PlanSelected','GP');
        scheme.put('OptionSelected','G');
        nlist.add(scheme);
        Map<String,object> reqData= new Map<String,object>();
        reqData.put('folioNumber','10422617134');
        reqData.put('StatementMode','Download');
        reqData.put('Frequency','M');
        reqData.put('fromDate','');
        reqData.put('toDate','');
        reqData.put('PeriodselectedType','');
        reqData.put('SchemeAndPlan',nlist);
        reqData.put('EmailID','test@abc.com');
        string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.GetCapitalGainorLossStatement(reqData);
        Test.stopTest();
        
        
    }
    @isTest
    static void fetchNCTQueryDetailsTest() {
        
        Map<String,object> reqData= new Map<String,object>();
        reqData.put('Folio','10422617134');
        string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        
       // Test.startTest();
       // Map<String,Object> response = CR_KfintechApiController.fetchNCTQueryDetails(reqData);
       // Test.stopTest();
        
        
    }
  /*  @isTest
    static void agentExtensionStatusTest(){
        Test.startTest();
        CR_KfintechApiController.agentExtensionStatusAPI('6','1234','97');
        CR_KfintechApiController.agentExtensionStatusAPII('6','1234','97'); 
        Test.stopTest();   
    }*/
    @isTest
    static void fGetDownloadARNBasedAccountStatTest() {
        
        Map<String, Object> requestMap = new Map<String, Object>{
            'FolioNumber' => '1072273365',
                'FromDate' => '',
                'ToDate' => '',
                'EmailID' => 'kaushik.miryala@kfintech.com',
                'StatementType' => 'Email',
                'Frequency' => 'M',
                'SOA_Detail' => 'D',
                'ARNCode' => 'ARN-27272',
                'agentname' => 'Nalli Surendra Prasad Rao',
                'SchemeAndPlan' => new List<Map<String, String>>{
                    new Map<String, String>{
                        'Schemes' => 'ALL',
                            'Plan' => '',
                            'Option' => ''
                            }
                }
        };
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        
        Test.startTest();
        Map<String,Object> response = CR_KfintechApiController.GetDownloadARNBasedAccountStat(requestMap);
        Test.stopTest();
        
        
    }
    
    // Mock class for HTTP callouts
    private class KfintechAPIMock implements HttpCalloutMock {
        //private Integer statusCode;
        //private String body;
        private String encodedResponse;
        
        public KfintechAPIMock(String encodedResponse) {
            // this.statusCode = statusCode;
            //this.body = body;
            this.encodedResponse = encodedResponse;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(encodedResponse);
            return res;
        }
    }
    
     @isTest
    static void agentExtensionStatusAPITest() {
         
        response = '{"status":{"statuscode":"200","message":"Success"},"response":{"list":[{"AgentId":"4018","ServiceID":"26","ReturnCode":"0","ReturnMessage":"CRMF, CRMF VRM, CRMF VRM Inbound, CRMF DIST - EAST, CRMF DIST - WEST, CRMF DIST - NORTH, CRMF DIST - SOUTH, CRMF SALES FORCE, CRMF Investor OUTBOUND, CRMF Distributor Outbound"}]}}';
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        Map<String, Object> response = CR_KfintechApiController.agentExtensionStatusAPI('8', '4011', '26');
        CR_KfintechApiController.agentExtensionStatusAPII('6','1234','97');
        Test.stopTest();
        
        
        
        
    }
    
    @isTest
    static void sendcasetoKbolt() {
         Contact testContact = new Contact(LastName = 'Test Contact');
        insert testContact;
        Case testCase = new Case(
            ContactId = testContact.Id,
            Origin = 'Phone',
            CR_Folio_Number__c = 'FN123',
            Status = 'Assigned'
        );
        insert testCase;
         
        response = '{"status":[{"statuscode":"200","message":"success"}],"response":[{"Refno":609215399.0}]}';
            string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));
        
        Test.startTest();
        CR_KfintechApiController.SendCaseDetailsToKBOLT(testCase.Id);
        Test.stopTest();
        
        
        
        
    }
    
}