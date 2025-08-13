@isTest
public class CR_CalculateCallLogTimeBatchTest {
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
                Call_Type__c ='Incoming Call',
                IVR_Language__c = 'English' , 
                Caller_Type__c = 'Investor',
                DNI__c = 'CRMF Investor',
                CallStartTime__c = System.Now(),
                IVRCallRingTime__c = System.Now(),
                IVRCallAnsweredTime__c = System.now().addHours(1),
                Type__c = 'Agent Call',
                Agent__c=testUser.Id
            );
            insert callLog;
            
            CR_Call_Log__c callLog1 = new CR_Call_Log__c(
                Call_Number__c = '1234567890',
                Call_Status__c = 'Ringing',
                IVR_Language__c = 'English' , 
                Caller_Type__c = 'Investor',
                DNI__c = 'CRMF Investor',
                CallStartTime__c = System.Now(),
                Menu_Traversal__c ='RECIEVED;ENGLISH;SEARCHAGENT;AGENT;CALLBACK;AGENT;BUSY;AGENT;AGENT;CALLBACK;AGENT;END'
            );
            insert callLog1;
            
            List<Agent_Call_Log__c> agentLogList = new List<Agent_Call_Log__c>();
            // Create initial Agent_Call_Log__c
            Agent_Call_Log__c agentLog1 = new Agent_Call_Log__c(
                Agent__c = testUser.Id,
                Call_Log__c = callLog.Id,
                CallNumber__c = '1234567890',
                Type__c = 'Talk',
                Call_Start_Time__c = System.now(), 
                Call_End_Time__c = System.now().addMinutes(3)
            );
            agentLogList.add(agentLog1) ;
            
            Agent_Call_Log__c agentLog2 = new Agent_Call_Log__c(
                Agent__c = testUser.Id,
                Call_Log__c = callLog.Id,
                CallNumber__c = '1234567890',
                Type__c = 'Hold',
                Call_Start_Time__c = System.now(), 
                Call_End_Time__c = System.now().addMinutes(1)
            );
            agentLogList.add(agentLog2) ;
             Agent_Call_Log__c agentLog3 = new Agent_Call_Log__c(
                Agent__c = testUser.Id,
                Call_Log__c = callLog.Id,
                CallNumber__c = '1234567890',
                Type__c = 'Wrap-up',
                Call_Start_Time__c = System.now(), 
                Call_End_Time__c = System.now().addMinutes(1)
            );
            agentLogList.add(agentLog3) ;
            
            Insert agentLogList;
            
        }
    }
    @isTest
    static void testCR_CallCenterLogReportBatch() {
        Test.StartTest();
        Database.executeBatch(new CR_CalculateCallLogTimeBatch(' ',false), 200); 
        Test.StopTest();
    }
}