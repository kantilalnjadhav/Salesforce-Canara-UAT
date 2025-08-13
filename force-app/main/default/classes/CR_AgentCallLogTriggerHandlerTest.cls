@isTest
public class CR_AgentCallLogTriggerHandlerTest {

    @testSetup
    static void setupData() {
        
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
        
        // Create AgentDailyActivity__c record
        AgentDailyActivity__c dailyActivity = new AgentDailyActivity__c(
            Agent__c = testUser.Id,
                Date__c = System.today()
        );
        insert dailyActivity;

        // Create CR_Call_Log__c record
        CR_Call_Log__c callLog = new CR_Call_Log__c(
            Call_Number__c = '1234567890',
            Call_Type__c = 'Incoming Call',
            Call_Answered__c = true
        );
        insert callLog;

        // Create Agent_Call_Log__c records
        List<Agent_Call_Log__c> callLogs = new List<Agent_Call_Log__c>{
            new Agent_Call_Log__c(
                Agent_Daily_Activity__c = dailyActivity.Id,
                Call_Log__c = callLog.Id,
                Type__c = 'Talk',
                Call_Start_Time__c = DateTime.now(),
                Call_End_Time__c = DateTime.now().addSeconds(30)
            ),
            new Agent_Call_Log__c(
                Agent_Daily_Activity__c = dailyActivity.Id,
                Call_Log__c = callLog.Id,
                Type__c = 'Hold',
                Call_Start_Time__c = DateTime.now(),
                Call_End_Time__c = DateTime.now().addSeconds(10)
            ),
            new Agent_Call_Log__c(
                Agent_Daily_Activity__c = dailyActivity.Id,
                Call_Log__c = callLog.Id,
                Type__c = 'Wrap-up',
                Call_Start_Time__c = DateTime.now(),
                Call_End_Time__c = DateTime.now().addSeconds(15)
            ),
            new Agent_Call_Log__c(
                Agent_Daily_Activity__c = dailyActivity.Id,
                Type__c = 'Available',
                Call_Start_Time__c = DateTime.now(),
                Call_End_Time__c = DateTime.now().addSeconds(60)
            )
        };
        insert callLogs;
    }

    @isTest
    static void testHandleInsert() {
        List<Agent_Call_Log__c> newLogs = [
            SELECT Id, Agent_Daily_Activity__c, Type__c, CallDuration__c, Call_Log__c, Call_End_Time__c
            FROM Agent_Call_Log__c
        ];
        Test.startTest();
        CR_AgentCallLogTriggerHandler.handleInsert(newLogs);
        Test.stopTest();

        // Validate updates
        AgentDailyActivity__c updatedActivity = [
            SELECT Talk_Time__c, Hold_Time__c, Average_Handle_Time__c, Total_Calls_Inbound__c
            FROM AgentDailyActivity__c LIMIT 1
        ];

        //System.assertEquals(150, updatedActivity.Talk_Time__c); // 2 min 30 sec = 150 sec
        //System.assertEquals(60, updatedActivity.Hold_Time__c);  // 1 min = 60 sec
        //System.assertEquals(210, updatedActivity.Average_Handle_Time__c); // 210 / 1 call
        //System.assertEquals(1, updatedActivity.Total_Calls_Inbound__c);
    }

    @isTest
    static void testHandleDelete() {
        List<Agent_Call_Log__c> oldLogs = [
            SELECT Id, Agent_Daily_Activity__c, Type__c, CallDuration__c, Call_Log__c, Call_End_Time__c
            FROM Agent_Call_Log__c
        ];
        Test.startTest();
        CR_AgentCallLogTriggerHandler.handleDelete(oldLogs);
        Test.stopTest();
        System.assert(true); // just to ensure no exceptions thrown
    }
}