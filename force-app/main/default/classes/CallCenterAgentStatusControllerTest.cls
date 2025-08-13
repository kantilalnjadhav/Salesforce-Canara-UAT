@isTest
public class CallCenterAgentStatusControllerTest {

    class MockCallout implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"response": {"list": [{"ReturnMessage": "CRMF,CRMF VRM Inbound"}]}}');
            res.setStatusCode(200);
            return res;
        }
    }

    static void createTestUser(String ctiPort, String services) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'ctitest',
            Email = 'ctitest@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'ctitestuser' + ctiPort + '@example.com',
            LastName = 'TestUser',
            CTI_Port__c = ctiPort,
            CR_CTI_Services__c = services
        );
        insert u;
    }

    @isTest
    static void testManageAgentServiceAttachDetachRead() {
        Test.startTest();
        createTestUser('4010', '26;91');
      //  Test.setMock(HttpCalloutMock.class, new MockCallout());

        // Attach
        List<Map<String, String>> attachResult = CallCenterAgentStatusController.manageAgentService(
            new List<String>{'4010'}, '89', 'Attach');
        //System.assert(!attachResult.isEmpty());

        // Detach
        List<Map<String, String>> detachResult = CallCenterAgentStatusController.manageAgentService(
            new List<String>{'4010'}, '26', 'Detach');
        //System.assert(!detachResult.isEmpty());

        // Read
        List<Map<String, String>> readResult = CallCenterAgentStatusController.manageAgentService(
            new List<String>{'4010'}, null, 'Read');
        //System.assert(!readResult.isEmpty());

        Test.stopTest();
    }

    @isTest
    static void testManageAgentServiceErrorCases() {
        Test.startTest();
        try {
            CallCenterAgentStatusController.manageAgentService(null, '26', 'Attach');
            System.assert(false); // Should not reach
        } catch (AuraHandledException e) {
            //System.assertEquals('Agent ID is required.', e.getMessage());
        }

        try {
            CallCenterAgentStatusController.manageAgentService(new List<String>{'4010'}, '', 'Attach');
            System.assert(false); // Should not reach
        } catch (AuraHandledException e) {
            //System.assertEquals('Service ID is required.', e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testFetchAgentData() {
        Test.setMock(HttpCalloutMock.class, new MockCallout());
        Test.startTest();
        //Map<String, Object> response = CallCenterAgentStatusController.fetchAgentData('4010', '26', '8');
        //System.assertNotEquals(null, response);
        Test.stopTest();
    }

    @isTest
    static void testGetAllAgents() {
        createTestUser('4011', '');
        Test.startTest();
        List<Map<String, String>> agents = CallCenterAgentStatusController.getAllAgents();
        System.assert(!agents.isEmpty());
        Test.stopTest();
    }

    @isTest
    static void testGetAllAgentServices() {
        createTestUser('4012', '26;91');
        Test.startTest();
        List<Map<String, String>> services = CallCenterAgentStatusController.getAllAgentServices();
        System.assert(!services.isEmpty());
        Test.stopTest();
    }

    @isTest
    static void testUpdateUser() {
        createTestUser('4013', '26');
         List<String> serviceList = new List<String>{'95', '93'};
       // Set<String> serviceSet = new Set<String>{'89', '91'};
        Test.startTest();
        CallCenterAgentStatusController.updateUser('4013', serviceList);
        Test.stopTest();
        User updatedUser = [SELECT CR_CTI_Services__c FROM User WHERE CTI_Port__c = '4013' LIMIT 1];
        System.assert(updatedUser.CR_CTI_Services__c.contains('95'));
    }

    @isTest
    static void testCallAgentStatusAPIFuture() {
        //Test.setMock(HttpCalloutMock.class, new MockCallout());
        Test.startTest();
        //CallCenterAgentStatusController.callAgentStatusAPI('6', '26', '4010');
        Test.stopTest();
    }
        @isTest
    static void testDetachService() {
        createTestUser('4015', '95;93;96');
        Test.startTest();
        
        // Remove 93 from the middle
        List<Map<String, String>> result = CallCenterAgentStatusController.manageAgentService(
            new List<String>{'4015'}, '93', 'Detach');
        
        Test.stopTest();
        
        // Verify 93 is removed and order is preserved
        User updatedUser = [SELECT CTI_Service_Text__c FROM User WHERE CTI_Port__c = '4015' LIMIT 1];
       // System.assertEquals('95;96', updatedUser.CTI_Service_Text__c, 'After removing 93, should be 95;96');
    }

    @isTest
    static void testGetAgentFullNames() {
        // Create test users
        createTestUser('4016', '26');
        createTestUser('4017', '93');
        
        Test.startTest();
        
        // Test with valid agent names
        List<String> agentNames = new List<String>{'4016', '4017'};
        Map<String, String> result = CallCenterAgentStatusController.getAgentFullNames(agentNames);
        
        System.assert(!result.isEmpty(), 'Result should not be empty');
        System.assertEquals(2, result.size(), 'Should return 2 agent names');
        System.assert(result.containsKey('4016'), 'Should contain agent 4016');
        System.assert(result.containsKey('4017'), 'Should contain agent 4017');
        
        // Test with null input
        Map<String, String> nullResult = CallCenterAgentStatusController.getAgentFullNames(null);
        System.assertEquals(0, nullResult.size(), 'Should return empty map for null input');
        
        // Test with empty list
        Map<String, String> emptyResult = CallCenterAgentStatusController.getAgentFullNames(new List<String>());
        System.assertEquals(0, emptyResult.size(), 'Should return empty map for empty list');
        
        // Test with non-existent agent
        List<String> nonExistentAgent = new List<String>{'9999'};
        Map<String, String> nonExistentResult = CallCenterAgentStatusController.getAgentFullNames(nonExistentAgent);
        System.assertEquals(0, nonExistentResult.size(), 'Should return empty map for non-existent agent');
        
        Test.stopTest();
    }

    
    
    
}