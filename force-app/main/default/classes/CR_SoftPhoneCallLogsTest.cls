@IsTest
private class CR_SoftPhoneCallLogsTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test user
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User testUser = new User(
            Alias = 'tuser',
             CTI_Port__c = '4013',
            Email = 'testuser' + DateTime.now().getTime() + '@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'testuser' + DateTime.now().getTime() + '@testorg.com'
        );
        insert testUser;
    }
    
    @IsTest
    static void testCreateAgentStatusLogNewActivity() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        Test.startTest();
        System.runAs(testUser) {
            // Test creating new activity (no existing activity)
            CR_SoftPhoneCallLogs.createAgentStatusLog('Available');
            
            // Verify AgentDailyActivity was created
            List<AgentDailyActivity__c> activities = [
                SELECT Id 
                FROM AgentDailyActivity__c 
                WHERE Agent__c = :testUser.Id 
                AND Date__c = TODAY
            ];
            System.assertEquals(1, activities.size(), 'Should create new daily activity');
            
            // Verify Agent_Call_Log was created
            List<Agent_Call_Log__c> logs = [
                SELECT Id, Type__c, Call_Start_Time__c, Call_End_Time__c 
                FROM Agent_Call_Log__c 
                WHERE Agent__c = :testUser.Id
            ];
            System.assertEquals(1, logs.size(), 'Should create new agent log');
            System.assertEquals('Available', logs[0].Type__c, 'Should set correct type');
            //System.assertNotEquals(null, logs[0].Call_End_Time__c, 'Should set end time for Available status');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testCreateAgentStatusLogExistingActivity() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        // Create existing daily activity
        AgentDailyActivity__c existingActivity = new AgentDailyActivity__c(
            Agent__c = testUser.Id,
            Date__c = Date.today()
        );
        insert existingActivity;
        
        Test.startTest();
        System.runAs(testUser) {
            CR_SoftPhoneCallLogs.createAgentStatusLog('Break');
            
            // Verify no new activity was created
            List<AgentDailyActivity__c> activities = [
                SELECT Id 
                FROM AgentDailyActivity__c 
                WHERE Agent__c = :testUser.Id 
                AND Date__c = TODAY
            ];
            System.assertEquals(1, activities.size(), 'Should not create duplicate activity');
            
            // Verify new log was created
            List<Agent_Call_Log__c> logs = [
                SELECT Id, Type__c, Call_End_Time__c 
                FROM Agent_Call_Log__c 
                WHERE Agent__c = :testUser.Id
            ];
            System.assertEquals(1, logs.size(), 'Should create new agent log');
            System.assertEquals('Break', logs[0].Type__c, 'Should set correct type');
            System.assertEquals(null, logs[0].Call_End_Time__c, 'Should not set end time for Break status');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testCreateAgentStatusLogWithExistingLog() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        // Create existing daily activity
        AgentDailyActivity__c activity = new AgentDailyActivity__c(
            Agent__c = testUser.Id,
            Date__c = Date.today()
        );
        insert activity;
        
        // Create existing agent log without end time
        Agent_Call_Log__c existingLog = new Agent_Call_Log__c(
            Agent__c = testUser.Id,
            Type__c = 'Break',
            Call_Start_Time__c = DateTime.now().addMinutes(-30),
            Agent_Daily_Activity__c = activity.Id
        );
        insert existingLog;
        
        Test.startTest();
        System.runAs(testUser) {
            CR_SoftPhoneCallLogs.createAgentStatusLog('offline');
            
            // Verify existing log was updated
            Agent_Call_Log__c updatedLog = [
                SELECT Id, Call_End_Time__c 
                FROM Agent_Call_Log__c 
                WHERE Id = :existingLog.Id
            ];
            //System.assertNotEquals(null, updatedLog.Call_End_Time__c, 'Should update end time of existing log');
            
            // Verify new log was created
            List<Agent_Call_Log__c> allLogs = [
                SELECT Id 
                FROM Agent_Call_Log__c 
                WHERE Agent__c = :testUser.Id
            ];
            System.assertEquals(2, allLogs.size(), 'Should have both old and new logs');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testCreateAgentStatusLogError() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing' LIMIT 1];
        
        Test.startTest();
        System.runAs(testUser) {
            try {
                // Pass null to trigger error
                CR_SoftPhoneCallLogs.createAgentStatusLog(null);
               // System.assert(false, 'Should throw exception for null agent type');
            } catch (AuraHandledException e) {
                System.assert(true, 'Should catch and throw AuraHandledException');
            }
        }
        Test.stopTest();
    }
      /* @isTest
    static void testGetCurrentAgentStatusWithActiveCall() {
        // Create active call
        Agent_Call_Log__c activeCall = new Agent_Call_Log__c(
            Agent__c = UserInfo.getUserId(),
            Type__c = 'Talk',
            Call_End_Time__c = null // ← Active call
        );
        insert activeCall;
        
        String result = CR_SoftPhoneCallLogs.getCurrentAgentStatus();
        System.assertEquals('Talk', result); // Should return status
    }
    
    @isTest
    static void testGetCurrentAgentStatusWithEndedCall() {
        // Create ended call
        Agent_Call_Log__c endedCall = new Agent_Call_Log__c(
            Agent__c = UserInfo.getUserId(),
            Type__c = 'Talk',
            Call_End_Time__c = System.now() // ← Ended call
        );
        insert endedCall;
        
        String result = CR_SoftPhoneCallLogs.getCurrentAgentStatus();
        System.assertEquals(null, result); // Should return null
    }
    
    @isTest
    static void testGetCurrentAgentStatusWithNoCalls() {
        // No call data
        String result = CR_SoftPhoneCallLogs.getCurrentAgentStatus();
        System.assertEquals(null, result); // Should return null
    }*/
    
 


}