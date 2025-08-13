@isTest
public class CR_ComplainsReportingHandlerTest {
     @isTest
    static void testProcessNotifications() {
        // Create test data
        User manager = createTestUser('Manager');
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        update new User(Id = currentUser.Id, ManagerId = manager.Id);
        
        CR_Complaince_Reporting__c oldRecord1 = new CR_Complaince_Reporting__c(
            CR_Manager__c = manager.Id,
            CR_Person__c = currentUser.Id,
            CR_Document_Name__c = 'Report 1',
            CR_Status__c = ''
        );
        insert oldRecord1;

        CR_Complaince_Reporting__c oldRecord2 = new CR_Complaince_Reporting__c(
            CR_Manager__c = manager.Id,
            CR_Person__c = currentUser.Id,
            CR_Document_Name__c = 'Report 2',
            CR_Status__c = ''
        );
        insert oldRecord2;
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test data'),
            FirstPublishLocationId = oldRecord1.Id 
        );
        insert contentVersion;
        

        // Create updated versions of the records
        oldRecord1.CR_Status__c = 'Approved';
        oldRecord2.CR_Status__c = 'Rejected';

        // Perform actual updates to trigger the update trigger
        Test.startTest();
        update oldRecord1;
        update oldRecord2;
        Test.stopTest();
        Map <Id, List<ContentVersion>> attachments = CR_ComplainsReportingHandler.getAttachments(new List<Id>{oldRecord1.Id});

    }

    private static User createTestUser(String roleName) {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = roleName,
            LastName = 'Test',
            Alias = roleName.substring(0, 5),
            Email = roleName + '@example.com',
            Username = roleName + System.currentTimeMillis() + '@example.com',
            ProfileId = profile.Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        return testUser;
    }
}