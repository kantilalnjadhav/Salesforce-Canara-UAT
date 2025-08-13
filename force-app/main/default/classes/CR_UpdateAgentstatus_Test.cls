@isTest
public class CR_UpdateAgentstatus_Test {
  
    static testMethod void testQueueableAndScheduler() {
   
        // Create test Agent_Daily_Activity
        AgentDailyActivity__c dailyActivity = new AgentDailyActivity__c(
            Date__c = Date.today()
        );
        insert dailyActivity;

        // Create test User
        User u = new User(
            Username = 'testuser012025@example.com',
            Alias = 't5user',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            FirstName = 'Test',
            LastName = 'User',
            CTI_Port__c = '12345',
            CR_CTI_Services__c = '26'
        );
        insert u;

        // Create Agent_Call_Log__c
        Agent_Call_Log__c callLog = new Agent_Call_Log__c(
            Agent__c = u.Id,
            Agent_Daily_Activity__c = dailyActivity.Id,
            Type__c = 'Available',
            Call_Start_Time__c = System.now().addMinutes(-65)
        );
        insert callLog;
        string response = '{"response":{"list":[{"AgentName":"12345","ExtStatus":"LOGOFF"}]}}';
        string encodedResponse = CR_Utility.EncodingUtility(response); 
        Test.setMock(HttpCalloutMock.class, new KfintechAPIMock(encodedResponse));

       
        // Run Scheduler
        Test.startTest();
        String cronExp = '0 0 0 15 10 ? 2025'; 
        System.schedule('AgentStatusScheduler', cronExp, new CR_ScheduleAgentStatusCheck());
        Test.stopTest();
    }
    
    
    private class KfintechAPIMock implements HttpCalloutMock {
       
        private String encodedResponse;
        
        public KfintechAPIMock(String encodedResponse) {
            this.encodedResponse = encodedResponse;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(encodedResponse);
            return res;
        }
}
}