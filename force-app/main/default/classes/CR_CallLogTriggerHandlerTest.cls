@isTest
public class CR_CallLogTriggerHandlerTest {
    @isTest
    static void testHandleInsert() {
        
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
            Call_Answered__c = true,
            CallStartTime__c = DateTime.Now()
        );
        insert callLog;
        
    }
    
    
    
}