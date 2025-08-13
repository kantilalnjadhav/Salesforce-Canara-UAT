@isTest
public class CR_ApprovalHistoryControllerTest {

    @testSetup
    static void setupTestData() {
        // Create a test user for approval process
        User testUser = new User(
            Alias = 'tuser',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'testuser@example.com' + System.currentTimeMillis()
        );
        insert testUser;
          User testUser1 = new User(
            Alias = 'tuser1',
            Email = 'testuser@example2.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'testuser@example.com' + System.currentTimeMillis()
        );
        insert testUser1;
        
        // Create a test compliance report record
        CR_Complaince_Reporting__c report = new CR_Complaince_Reporting__c(CR_Document_Name__c ='testone',CR_Status__c='Pending');
        insert report;
        
    }

  

    @isTest
    static void testGetApprovalHistory() {
        // Fetch test data
        CR_Complaince_Reporting__c report = [SELECT Id,CR_Status__c FROM CR_Complaince_Reporting__c LIMIT 1];
        Test.startTest();
        	List<CR_ApprovalHistoryController.ApprovalHistoryWrapper> history = CR_ApprovalHistoryController.getApprovalHistory(report.Id);
        Test.stopTest();
       // System.assertNotEquals(0, history.size(), 'Approval history should not be empty');
    }
    @istest
    public static void approveRejectActionTest(){
        CR_Complaince_Reporting__c report = [SELECT Id,CR_Status__c FROM CR_Complaince_Reporting__c LIMIT 1];
        Test.startTest();
            CR_ApprovalHistoryController.approveRejectRequest(report.Id,true,'Approved');
            CR_ApprovalHistoryController.approveRejectRequest(report.Id,false,'Rejected');
        	CR_ApprovalHistoryController.logedinuserInfo(report.Id);
        Test.stopTest();
    }
}