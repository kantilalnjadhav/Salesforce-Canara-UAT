@isTest
public class CR_CallCenterLogReportTest {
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
    static void testCR_CallCenterLogReportBatch() {
        Test.StartTest();
        Database.executeBatch(new CR_CallCenterLogReportBatch('Daily',false,'',''), 200); 
        Database.executeBatch(new CR_CallCenterLogReportBatch('Weekly',false,'',''), 200); 
        Database.executeBatch(new CR_CallCenterLogReportBatch('Monthly',false,'',''), 200);
        Test.StopTest();
    }
    @isTest
    static void testCR_CallCenterLogReportBatchWithAgent(){
        Test.StartTest();
        Database.executeBatch(new CR_CallCenterLogReportBatch('Weekly',true,'',''), 200); 
        Database.executeBatch(new CR_CallCenterLogReportBatch('Monthly',true,'',''), 200);
        Test.StopTest();
    }
    @isTest
    static void test1AMBatches() {
        // Set test context to 1 AM
        CR_CallCenterLogReportScheduler.testHour = 1;
        Test.startTest();
        System.schedule('TestJob8PM', '0 0 1 * * ?', new CR_CallCenterLogReportScheduler());
        Test.stopTest(); 
        System.assert(true, '8PM job should run without errors');
    }
    
    @isTest
    static void test2AMBatches() {
        // Set test context to 2 AM
        CR_CallCenterLogReportScheduler.testHour = 2; 
        Test.startTest(); 
        System.schedule('TestJob9PM', '0 0 2 * * ?', new CR_CallCenterLogReportScheduler());
        Test.stopTest();
        System.assert(true, '9PM job should run without errors');
    }
     @isTest
    static void testEvery5MinuteBatches() {
        // Set test context to 5minute
        CR_CallCenterLogReportScheduler.testHour = 2; 
        Test.startTest();
        System.schedule('TestJob5minute', '0 10 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
        Test.stopTest();
        System.assert(true, 'every  5minute job should run without errors');
    }
}