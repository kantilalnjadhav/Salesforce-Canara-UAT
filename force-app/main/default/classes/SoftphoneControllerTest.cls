@isTest
public class SoftphoneControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create test user with unique username
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        String uniqueUsername = 'testuser' + DateTime.now().getTime() + '@testorg.com';
        
        User testUser = new User(
            Alias = 'tuser',
            Email = uniqueUsername,
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = uniqueUsername,
            CTI_Port__c = '1234',
            CTI_User_Password__c = 'test123',
            CTI_User_Preference__c = 'Available'
        );
        insert testUser;
        
        System.runAs(testUser) {
            // Create AgentDailyActivity
            AgentDailyActivity__c activity = new AgentDailyActivity__c(
                Agent__c = testUser.Id,
                Date__c = System.today()
            );
            insert activity;
            
            // Create initial CR_Call_Log__c
            CR_Call_Log__c callLog = new CR_Call_Log__c(
                Call_Number__c = '1234567890',
                Call_Status__c = 'Ringing',
                IVR_Language__c = 'English' , 
                Caller_Type__c = 'Investor'
            );
            insert callLog;
            
            // Create initial Agent_Call_Log__c
            Agent_Call_Log__c agentLog = new Agent_Call_Log__c(
                Agent__c = testUser.Id,
                Call_Log__c = callLog.Id,
                CallNumber__c = '1234567890',
                Type__c = 'Call',
                CallStatus__c = 'Ringing'
                //TotalHoldDuration__c = '00:00:30',
                // GrandTotalHoldTime__c = '00:01:00'
            );
            insert agentLog;
        }
    }
    @isTest
    static void testFetchLoginDetails() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());
        Test.startTest();
        String response = SoftphoneController.fetchLoginDetails('testUser', 'testPass');
        Test.stopTest();
        System.assert(response.contains('success'), 'Expected success in response');
    }
    @isTest 
    static void testNewCallDetailsSubmit(){
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());
        Test.startTest();
        String response = SoftphoneController.newCallDetailsSubmit('4010', '1234567890', '1001');
        Test.stopTest();
        System.assert(response.contains('success'),'Expected success in response');
        
    }
    
    @isTest
    static void testSearchPhoneNumber(){
        Account acc = new Account(Name = 'Test Account', Phone = '1234567890');
        insert acc;
        
        Test.startTest();
        String result  = SoftphoneController.searchPhoneNumber('1234567890');
        Test.stopTest();
        // system.assertEquals('Test Account', result, 'Exptected Account Name in result');
    }
    @isTest
    static void testGetRecordName(){
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Test.startTest();
        String result = SoftphoneController.getRecordName(acc.Id);
        Test.stopTest();
        System.assertEquals('Test Account', result, 'Expected account name');
        
    }
   
    @isTest
    static void testGetUserCTISettings() {
        // Create a test user
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com',
            Alias = 'testusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        
        System.runAs(testUser) {
            Test.startTest();
            SoftphoneController.CTIUserSettingsWrapper settings = SoftphoneController.getUserCTISettings();
            Test.stopTest();
            
            System.assertNotEquals(null, settings, 'Expected user settings');
        }
    }
    
    
    @isTest
    static void testUpdateUserCTISettings() {
        // Retrieve a valid picklist value
        Schema.DescribeFieldResult fieldResult = User.CTI_User_Preference__c.getDescribe();
        List<Schema.PicklistEntry> picklistValues = fieldResult.getPicklistValues();
        String validPicklistValue = picklistValues.isEmpty() ? null : picklistValues[0].getValue();
        System.assertNotEquals(null, validPicklistValue, 'Expected at least one valid picklist value.');
        
        // Create a test user
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com',
            Alias = 'testusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        
        System.runAs(testUser) {
            SoftphoneController.CTIUserSettingsWrapper wrapper = 
                new SoftphoneController.CTIUserSettingsWrapper('8080', 'password', validPicklistValue);
            
            Test.startTest();
            SoftphoneController.updateUserCTISettings(wrapper);
            Test.stopTest();
            
            // Verify update
            User updatedUser = [SELECT CTI_User_Preference__c FROM User WHERE Id = :testUser.Id];
            System.assertEquals(validPicklistValue, updatedUser.CTI_User_Preference__c, 'Picklist value should be updated correctly.');
        }
    }
    
    
    private class MockHttpResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"message": "success"}');
            return res;
        }
    }
    
    
    
    
    @IsTest
    static void testUpdateCallEndTime() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        CR_Call_Log__c callLog = [SELECT Id FROM CR_Call_Log__c WHERE Call_Number__c = '1234567890' LIMIT 1];
        
        Test.startTest();
        System.runAs(testUser) {
            String talkEndTime = DateTime.now().addMinutes(5).format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
            try {
                String result = SoftphoneController.updateCallEndTime('1234567890', talkEndTime, true);
                System.assertNotEquals(null, result, 'Should return call log Id');
            } catch(Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testUpdateCallStatus() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        Test.startTest();
        System.runAs(testUser) {
            String ringStartTime = DateTime.now().format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
            String ringEndTime = DateTime.now().addMinutes(1).format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
            String talkStartTime = DateTime.now().addMinutes(2).format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
            
            try {
                // Test different call states
                String result1 = SoftphoneController.updateCallStatus('1234567890', 'Ringing', ringStartTime, null, null, true);
                System.assertNotEquals(null, result1, 'Should return call log Id for Ringing status');
                
                String result2 = SoftphoneController.updateCallStatus('1234567890', 'Accepted', ringStartTime, ringEndTime, talkStartTime, true);
                System.assertNotEquals(null, result2, 'Should return call log Id for Accepted status');
                
                String result3 = SoftphoneController.updateCallStatus('1234567890', 'Disconnected', ringStartTime, ringEndTime, talkStartTime, true);
                System.assertNotEquals(null, result3, 'Should return call log Id for Disconnected status');
            } catch(Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testInsertOutboundCall() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        Test.startTest();
        System.runAs(testUser) {
            String ringStartTime = DateTime.now().format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
            try {
                String result = SoftphoneController.insertOutbountCall('9876543210', ringStartTime);
                System.assertNotEquals(null, result, 'Should return call log Id');
                
                // Verify records were created
                List<CR_Call_Log__c> callLogs = [SELECT Id FROM CR_Call_Log__c WHERE Call_Number__c = '9876543210'];
                System.assertEquals(1, callLogs.size(), 'Should create one call log');
                
                List<Agent_Call_Log__c> agentLogs = [SELECT Id FROM Agent_Call_Log__c WHERE CallNumber__c = '9876543210'];
                System.assertEquals(1, agentLogs.size(), 'Should create one agent log');
            } catch(Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
        }
        Test.stopTest();
    }
    
    
    @IsTest
    static void testUpdateCRCallLog() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        // Create test data
        CR_Call_Log__c callLog = new CR_Call_Log__c(
            Call_Number__c = '1234567890'
        );
        insert callLog;
        
        Test.startTest();
        System.runAs(testUser) {
            try {
                // Test case 1: Valid times provided
                String acceptTime = DateTime.now().format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
                String startTalkTime = DateTime.now().addMinutes(1).format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'');
                
                String result1 = SoftphoneController.updateCRCallLog('1234567890', acceptTime, startTalkTime);
                
                // Verify the call log exists before querying
                List<CR_Call_Log__c> updatedLogs = [
                    SELECT Id, Call_Type__c 
                    FROM CR_Call_Log__c 
                    WHERE Call_Number__c = '1234567890'
                ];
                
                if (!updatedLogs.isEmpty()) {
                    CR_Call_Log__c updatedLog = updatedLogs[0];
                    
                } else {
                    System.assert(false, 'Updated call log should exist');
                }
                
                // Test case 2: Non-existent call number
                String result2 = SoftphoneController.updateCRCallLog('9999999999', acceptTime, startTalkTime);
                System.assertEquals(null, result2, 'Should return null for non-existent call number');
                
                // Test case 3: Null times
                String result3 = SoftphoneController.updateCRCallLog('1234567890', null, null);
                
                // Verify the call log after null times update
                List<CR_Call_Log__c> nullTimeUpdatedLogs = [
                    SELECT Id, Call_Type__c 
                    FROM CR_Call_Log__c 
                    WHERE Call_Number__c = '1234567890'
                ];
                
                
                
            } catch (Exception e) {
                System.assert(false, 'Test should not throw exception: ' + e.getMessage());
            }
        }
        Test.stopTest();
    }
    
    // Also add negative test case
    @IsTest
    static void testUpdateCRCallLogNegative() {
        Test.startTest();
        // Test with invalid call number
        String result = SoftphoneController.updateCRCallLog(null, null, null);
        System.assertEquals(null, result, 'Should return null for invalid input');
        Test.stopTest();
    }
    @IsTest
    static void testCreateAgentStatusLog() {
        Test.startTest();
        // Test with invalid call number
        String result1 = SoftphoneController.createAgentStatusLog( '1234567890', 'Ringing', null, true);
        String result2 = SoftphoneController.createAgentStatusLog( '1234567890', 'Accepted', null, true);
        String result3 = SoftphoneController.createAgentStatusLog( '1234567890', 'Missed', null, true);
        String result4 = SoftphoneController.createAgentStatusLog( '1234567890', 'Disconnected', null, true);
        String result5 = SoftphoneController.createAgentStatusLog( '1234567890', 'Hold', null, true);
        String result6 = SoftphoneController.createAgentStatusLog( '1234567890', 'UnHold', null, true);
        // System.assertEquals(null, result, 'Should return null for invalid input');
        Test.stopTest();
    }
     @IsTest
    static void testCreateCase() {
        CR_Call_Log__c callLog = [Select Id From CR_Call_Log__c limit 1 ];
        Test.startTest();
        Case casereord = SoftphoneController.createCase( '1234567890', callLog.Id, true);
        SoftphoneController.getExistingCase('1234567890');
         SoftphoneController.createCaseFromCallLog(callLog.Id);
        SoftphoneController.getExistingCaseRecord('1234567890');
        Test.stopTest();
    }
    @IsTest
    static void testFetchCallerTypeandLanguage() {

        Test.startTest();
        SoftphoneController.fetchCallerTypeandLanguage('1234567890');
        SoftphoneController.updateAgentExtensionStatus('11','4018','26');
        Test.stopTest();
    }
}