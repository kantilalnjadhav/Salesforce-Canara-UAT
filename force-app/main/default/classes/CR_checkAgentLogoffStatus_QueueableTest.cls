@isTest
public class CR_checkAgentLogoffStatus_QueueableTest {

    public class MockLogoffCallout implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            String responseBody = '{"status":{"statuscode":"200","message":"Success"},"response":{"list":[{"ExtStatus":"LOGOFF","AgentName":"4010"}]}}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(responseBody);
            return res;
        }
    }

    public class MockNoDataFoundCallout implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            String responseBody = '{"status":{"statuscode":"201","message":"No Data Found"}}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(responseBody);
            return res;
        }
    }

    private static User createTestUser(String alias, String ctiPort) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User' + alias,
            Email = alias + '@example.com',
            Username = alias + '@example.com.test',
            Alias = alias,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            CTI_Port__c = ctiPort
        );
        insert u;
        return u;
    }

    @isTest
    static void test_LogoffResponse() {
        Test.setMock(HttpCalloutMock.class, new MockLogoffCallout());

        User u = createTestUser('logoff', '4010');

        AgentDailyActivity__c activity = new AgentDailyActivity__c(
            Agent__c = u.Id,
            Date__c = Date.today()
        );
        insert activity;

        CR_updateAgentStatus_Queueable.AgentStatusInfo info =
            new CR_updateAgentStatus_Queueable.AgentStatusInfo(u.Id, u.CTI_Port__c, activity.Id);

        Test.startTest();
        System.enqueueJob(new CR_checkAgentLogoffStatus_Queueable(new List<CR_updateAgentStatus_Queueable.AgentStatusInfo>{ info }));
        Test.stopTest();

        List<Agent_Call_Log__c> logs = [SELECT Type__c FROM Agent_Call_Log__c WHERE Agent__c = :u.Id];
        System.assertEquals(1, logs.size(), 'Should insert one Offline log');
        System.assertEquals('Offline', logs[0].Type__c);
    }

    @isTest
    static void test_NoDataFoundResponse() {
        Test.setMock(HttpCalloutMock.class, new MockNoDataFoundCallout());

        User u = createTestUser('nodata', '4011');

        AgentDailyActivity__c activity = new AgentDailyActivity__c(
            Agent__c = u.Id,
            Date__c = Date.today()
        );
        insert activity;

        CR_updateAgentStatus_Queueable.AgentStatusInfo info =
            new CR_updateAgentStatus_Queueable.AgentStatusInfo(u.Id, u.CTI_Port__c, activity.Id);

        Test.startTest();
        System.enqueueJob(new CR_checkAgentLogoffStatus_Queueable(new List<CR_updateAgentStatus_Queueable.AgentStatusInfo>{ info }));
        Test.stopTest();

        List<Agent_Call_Log__c> logs = [SELECT Type__c FROM Agent_Call_Log__c WHERE Agent__c = :u.Id];
        System.assertEquals(1, logs.size(), 'Should insert Offline log even if No Data Found');
        System.assertEquals('Offline', logs[0].Type__c);
    }
}