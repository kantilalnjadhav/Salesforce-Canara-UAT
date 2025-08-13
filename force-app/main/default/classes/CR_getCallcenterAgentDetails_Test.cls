@isTest
public class CR_getCallcenterAgentDetails_Test {
 @testSetup
    static void setupTestData() {
        // Create test users (Call Center Agents)
        Profile callCenterProfile = [SELECT Id FROM Profile WHERE Name = 'CR_BranchServiceAgent' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'Agent',
            Username = 'testagent009@anv.com',
            Email = 'testagent@example.com',
            Alias = 'testagt',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = callCenterProfile.Id,
            LanguageLocaleKey = 'en_US',
            CTI_Port__c = '4011'
        );
        insert testUser;
        
        // Create Agent Daily Activity
        AgentDailyActivity__c activity = new AgentDailyActivity__c(Date__c = Date.today(),Agent__c =testUser.Id);
        insert activity;
        
        // Create Call Log
        CR_Call_Log__c callLog = new CR_Call_Log__c(FromPhoneNumber__c = '1234567890', CLI__c = '0987654321',CallStartTime__c = System.now(),Trunk_View_Status__c ='Feedback');
        insert callLog;
        
        // Create Agent Call Log
        Agent_Call_Log__c agentLog = new Agent_Call_Log__c(
            Agent__c = testUser.Id,
            Call_Type__c = 'Incoming Call',
            Call_Log__c = callLog.Id,
            CallStatus__c = Null,
            Call_Start_Time__c = System.now().addMinutes(-5),
            Call_End_Time__c = System.now(),
            Type__c = 'Wrap-up',
            Agent_Daily_Activity__c = activity.Id
        );
        insert agentLog;
    }

    @isTest
    static void testGetAgentDetails() {
        user testuser = [SELECT ID From user where FirstName = 'Test'];
       // system.RunAs(testuser ){
        Test.startTest();
        CR_getCallcenterAgentDetails.getAgentDetails();
        CR_getCallcenterAgentDetails.getPicklistLabels('26');
        //CR_getCallcenterAgentDetails.trunkCallDetails();
        Test.stopTest();
        //}
        
      
    }
    
}