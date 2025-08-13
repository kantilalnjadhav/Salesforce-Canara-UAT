@isTest
public class CR_SendEmailWithAttachmentTest {

    @isTest
    static void testSendEmailWithAttachments() {
        // Test setup
        User manager = createTestUser('Manager');
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        update new User(Id = currentUser.Id, ManagerId = manager.Id);

        CR_Complaince_Reporting__c report = new CR_Complaince_Reporting__c(
            CR_Manager__c = manager.Id,
            CR_Person__c = currentUser.Id,
            CR_Document_Name__c = 'Test Document',
            CR_Valid_From_Date__c = Date.today(),
            CR_Valid_to_Date__c = Date.today().addDays(30)
        );
        insert report;

        ContentVersion contentVersion = createTestContentVersion(report.Id, 'Test File', 'Test content');
        String contentDocumentId = [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id
        ].ContentDocumentId;

        Test.startTest();
        CR_SendEmailWithAttachment.sendEmailWithAttachments(contentDocumentId, report.Id);
        Test.stopTest();

        
    }

    @isTest
    static void testUploadFileToServer() {
        CR_Complaince_Reporting__c report = new CR_Complaince_Reporting__c(
            CR_Manager__c = UserInfo.getUserId(),
            CR_Document_Name__c = 'Sample Document'
        );
        insert report;

        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Sample content'));
        Test.startTest();
        String contentDocumentId = CR_SendEmailWithAttachment.uploadFileToServer(
            report.Id,
            'SampleFile.txt',
            base64Data
        );
        Test.stopTest();

        // Assert the file was uploaded
        ContentDocument contentDoc = [
            SELECT Id FROM ContentDocument WHERE Id = :contentDocumentId
        ];
        System.assertNotEquals(null, contentDoc, 'ContentDocument should be created.');
    }

    @isTest
    static void testGetUserAndManager() {
        User manager = createTestUser('Manager');
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        update new User(Id = currentUser.Id, ManagerId = manager.Id);

        Test.startTest();
        Map<String, String> userInfo = CR_SendEmailWithAttachment.getUserAndManager();
        Test.stopTest();

        // Assert user and manager details are correct
        System.assertEquals(currentUser.Id, userInfo.get('userId'), 'User ID should match current user.');
        System.assertEquals(manager.Id, userInfo.get('managerId'), 'Manager ID should match manager.');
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

    private static ContentVersion createTestContentVersion(Id recordId, String title, String content) {
        Blob contentBlob = Blob.valueOf(content);
        ContentVersion contentVersion = new ContentVersion(
            Title = title,
            PathOnClient = title,
            VersionData = contentBlob,
            FirstPublishLocationId = recordId
        );
        insert contentVersion;
        return contentVersion;
    }
}