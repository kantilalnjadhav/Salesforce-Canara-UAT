@isTest
public class CR_updateAgentStatus_QueueableTest {

    @isTest
    static void testUpdateAgentStatusQueueable_Over60Minutes() {
       

        // Setup test profile
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        // Create test User with CTI_Port__c
        User u = new User(
            FirstName = 'Test',
            LastName = 'Agent',
            Email = 'agent@example.com',
            Username = 'agent111@example.com.test',
            Alias = 'agent1',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            CTI_Port__c = '4010'
        );
        insert u;

        // Create Agent Daily Activity
        AgentDailyActivity__c activity = new AgentDailyActivity__c(
            Agent__c = u.Id,
            Date__c = Date.today()
        );
        insert activity;

        // Create old Agent Call Log (more than 60 minutes ago)
        Agent_Call_Log__c oldLog = new Agent_Call_Log__c(
            Agent__c = u.Id,
            Type__c = 'Available',
            Call_Start_Time__c = System.now().addHours(-2),
            Agent_Daily_Activity__c = activity.Id
        );
        insert oldLog;

        // Also test one user with a recent log (less than 60 minutes)
        User u2 = new User(
            FirstName = 'Test',
            LastName = 'Agent2',
            Email = 'agent2@example.com',
            Username = 'agent2121@example.com.test',
            Alias = 'agent2',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            CTI_Port__c = '4011'
        );
        insert u2;

        AgentDailyActivity__c activity2 = new AgentDailyActivity__c(
            Agent__c = u2.Id,
            Date__c = Date.today()
        );
        insert activity2;

        Agent_Call_Log__c recentLog = new Agent_Call_Log__c(
            Agent__c = u2.Id,
            Type__c = 'Break',
            Call_Start_Time__c = System.now().addMinutes(-30),
            Agent_Daily_Activity__c = activity2.Id
        );
        insert recentLog;

        // Run the Queueable class
        Test.startTest();
        System.enqueueJob(new CR_updateAgentStatus_Queueable());
        Test.stopTest();

        // Assert the old log was updated
        Agent_Call_Log__c updatedLog = [
            SELECT Call_End_Time__c FROM Agent_Call_Log__c WHERE Id = :oldLog.Id
        ];
        System.assertNotEquals(null, updatedLog.Call_End_Time__c, 'Old log should have been closed.');

        // Assert the recent log was not updated
        Agent_Call_Log__c untouchedLog = [
            SELECT Call_End_Time__c FROM Agent_Call_Log__c WHERE Id = :recentLog.Id
        ];
        System.assertEquals(null, untouchedLog.Call_End_Time__c, 'Recent log should remain open.');
    }
}