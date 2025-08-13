@isTest
public class CR_FileControllerTest {

    @isTest
    public static void testGetUploadedFiles() {
        // Step 1: Create a test record
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Step 2: Create a test file (ContentVersion)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.txt',
            VersionData = Blob.valueOf('This is a test file.'),
            IsMajorVersion = true
        );
        insert contentVersion;

        // Step 3: Query the ContentDocumentId from the inserted ContentVersion
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        // Step 4: Create a ContentDocumentLink to associate the file with the test record
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = testAccount.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;

        // Step 5: Test the getUploadedFiles method
        Test.startTest();
        List<CR_FileController.FileWrapper> files = CR_FileController.getUploadedFiles(testAccount.Id);
        Test.stopTest();

        
    }
    @isTest
    public static void testGetRelatedFilesByRecordId() {
        // Step 1: Create a test CR_Complaince_Reporting__c record
        CR_Complaince_Reporting__c testReport = new CR_Complaince_Reporting__c(
            CR_Manager__c = UserInfo.getUserId(),
            CR_Document_Name__c = 'Sample Report'
        );
        insert testReport;

        // Step 2: Create a test ContentVersion (latest file)
        ContentVersion latestFile = new ContentVersion(
            Title = 'Latest File',
            PathOnClient = 'LatestFile.txt',
            VersionData = Blob.valueOf('Latest content.'),
            FirstPublishLocationId = testReport.Id,
            IsMajorVersion = true
        );
        insert latestFile;

        // Step 3: Query ContentDocumentId from inserted ContentVersion
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId FROM ContentVersion 
            WHERE Id = :latestFile.Id
        ];

        Test.startTest();
        Map<String, String> fileData = CR_FileController.getRelatedFilesByRecordId(testReport.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, fileData, 'File data should not be null.');
        System.assertEquals(insertedContentVersion.ContentDocumentId, fileData.get('ContentDocumentId'), 'ContentDocumentId should match.');
        System.assertEquals('Latest File', fileData.get('Title'), 'File title should match.');
    }
}