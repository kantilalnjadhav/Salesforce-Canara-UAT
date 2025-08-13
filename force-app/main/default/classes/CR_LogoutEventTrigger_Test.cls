@isTest
public class CR_LogoutEventTrigger_Test {
    
    @testSetup
    static void setupData() {
        DateTime dateNow = System.now();
        Date dateToday = dateNow.date();
        // Create test user with CTI_Port__c populated
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User u = new User(
            Alias = 'tuser',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com',
            CTI_Port__c = '12345'
        );
        insert u;

        // Create related Agent_Daily_Activity__c record
        AgentDailyActivity__c activity = new AgentDailyActivity__c(
            Agent__c = u.Id,
            Date__c = dateToday 
        );
        insert activity;

        // Insert existing Agent_Call_Log__c (not Offline type)
        Agent_Call_Log__c log = new Agent_Call_Log__c(
            Agent__c = u.Id,
            Agent_Daily_Activity__c = activity.Id,
            Type__c = 'Available',
            Call_Start_Time__c = System.now().addMinutes(-5),
            Call_End_Time__c = System.now().addMinutes(-1)
        );
        insert log;
        log.Call_End_Time__c = System.now().addMinutes(-2);
        update log;
    }

    @isTest
    static void testLogoutEvent() {
        // Get the test user
       User testUser = [SELECT Id FROM User WHERE CTI_Port__c ='12345' LIMIT 1];
        system.debug('testUser'+testUser);
        system.RunAs(testUser){
        Test.startTest();
      LogoutEventStream logoutEvent = new LogoutEventStream();
       logoutEvent.UserId = testUser.Id;
        
     CR_LogoutEventTrigger_Handler.handleLogoutEvent(new List<LogoutEventStream>{ logoutEvent });
   
    Test.stopTest();
        }  
              
    }
    @isTest
static void testLogoutEventTrigger() {
    User testUser = [SELECT Id FROM User WHERE CTI_Port__c = '12345' LIMIT 1];
    
    
        Test.startTest();
        
        
        LogoutEventStream logoutEvent = new LogoutEventStream(UserId = testUser.Id);
        EventBus.publish(new List<LogoutEventStream>{ logoutEvent });
        
        Test.stopTest();
    
    
}
}