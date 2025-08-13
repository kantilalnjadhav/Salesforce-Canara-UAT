@isTest
public class CR_callLogController_Test {
    
    @testSetup
    static void setupTestData() {
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser@example.com' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        
        
        CR_Call_Log__c testCallLog1 = new CR_Call_Log__c(
            FromPhoneNumber__c = '1234567890',
            CLI__c = '1234567890',
            Call_Number__c = '1234567890',
            Call_Type__c = 'Incoming Call',
            CallStartTime__c = System.now(),
            Agent__c = testUser.Id
        );
        
        
        CR_Call_Log__c testCallLog2 = new CR_Call_Log__c(
            FromPhoneNumber__c = '1234567890',
            CLI__c = '1234567890',
            Call_Number__c = '1234567890',
            Call_Type__c = 'Missed Call',
            CallStartTime__c = System.now(),
            Agent__c = testUser.Id
        );
        
        CR_Call_Log__c testCallLog3 = new CR_Call_Log__c(
            FromPhoneNumber__c = '1234567890',
            CLI__c = '1234567890',
            Call_Number__c = '1234567890',
            Call_Type__c = 'Outgoing Call',
            CallStartTime__c = System.now(),
            Agent__c = testUser.Id
        );
        
        insert new List<CR_Call_Log__c>{ testCallLog1, testCallLog2, testCallLog3 };
   }
    
    @isTest
    static void testGetCallLogs() {
        // Run the method as the test user
        User testUser = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];
        System.runAs(testUser){
            Test.startTest();
            List<CR_callLogController.CallLogWrapper> callLogs = CR_callLogController.getCallLogs();
            Test.stopTest();
        }
        
    }
}